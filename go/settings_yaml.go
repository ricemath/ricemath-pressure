package pressure

import "strings"

// yamlItem retains the original byte spans for diagnostic errors.
type yamlItem struct {
	key, value                                   string
	line, keyStart, keyEnd, valueStart, valueEnd int
}

func word(text string) bool {
	if text == "" {
		return false
	}
	for _, c := range text {
		if !(c >= 'a' && c <= 'z' || c >= 'A' && c <= 'Z' || c >= '0' && c <= '9' || strings.ContainsRune("_.+-", c)) {
			return false
		}
	}
	return true
}

func yamlPair(content string, line, start int) (yamlItem, bool, error) {
	fail := func(kind string) error {
		return &ConfigError{Kind: kind, Line: line, Start: start, End: start + len(content)}
	}
	colon := -1
	for i, c := range content {
		if c == ':' && (i+1 == len(content) || content[i+1] == ' ') {
			colon = i
			break
		}
	}
	if colon < 0 {
		return yamlItem{}, false, fail("BadSyntax")
	}
	key := content[:colon]
	if key != "" && strings.ContainsRune("\"'&*!?{[|>%@`", rune(key[0])) {
		return yamlItem{}, false, fail("NotSupported")
	}
	if !word(key) {
		return yamlItem{}, false, fail("BadSyntax")
	}
	tail := strings.TrimLeft(content[colon+1:], " ")
	valueStart := start + len(content) - len(tail)
	item := yamlItem{key: key, line: line, keyStart: start, keyEnd: start + len(key), valueStart: valueStart}
	if tail == "" || strings.HasPrefix(tail, "#") {
		return item, true, nil
	}
	if tail[0] == '\'' || tail[0] == '"' {
		end := strings.IndexByte(tail[1:], tail[0])
		if end < 0 {
			return item, false, fail("BadSyntax")
		}
		rest := tail[end+2:]
		trimmed := strings.TrimLeft(rest, " ")
		if trimmed != "" && !(len(trimmed) < len(rest) && strings.HasPrefix(trimmed, "#")) {
			return item, false, fail("BadSyntax")
		}
		item.value = tail[1 : end+1]
		item.valueStart++
		item.valueEnd = item.valueStart + len(item.value)
		return item, false, nil
	}
	if strings.ContainsRune("&*!?{[|>%@`", rune(tail[0])) {
		return item, false, fail("NotSupported")
	}
	if end := strings.Index(tail, " #"); end >= 0 {
		tail = tail[:end]
	}
	item.value = strings.TrimRight(tail, " ")
	for _, c := range item.value {
		if !(word(string(c)) || c == '/' || c == ' ' && strings.Contains(item.value, "/")) {
			return item, false, fail("BadSyntax")
		}
	}
	item.valueEnd = item.valueStart + len(item.value)
	return item, false, nil
}

type yamlParser struct {
	active, section, content bool
	l1, l2                   int
	parent                   string
	pending                  *yamlItem
	pendingDeep              bool
}

// parseLine follows the two indentation levels of spec/settings.md, section 3.1.
func (p *yamlParser) parseLine(raw string, line, offset int) (*yamlItem, error) {
	raw = strings.TrimSuffix(raw, "\r")
	content := strings.TrimLeft(raw, " \t")
	indent := len(raw) - len(content)
	content = strings.TrimRight(content, " \t")
	if content == "" || strings.HasPrefix(content, "#") {
		return nil, nil
	}
	fail := func(kind string) error {
		return &ConfigError{Kind: kind, Line: line, Start: offset + indent, End: offset + indent + len(content)}
	}
	if strings.Contains(raw[:indent], "\t") {
		if p.active {
			return nil, fail("BadSyntax")
		}
		return nil, nil
	}
	if !p.content && content == "---" {
		p.content = true
		return nil, nil
	}
	p.content = true
	if indent == 0 {
		if p.pending != nil {
			return nil, &ConfigError{Kind: "BadSyntax", Line: p.pending.line, Start: p.pending.keyStart, End: p.pending.keyEnd}
		}
		colon := strings.Index(content, ":")
		if colon < 0 || colon+1 < len(content) && content[colon+1] != ' ' {
			if !p.active {
				return nil, nil
			}
			if strings.HasPrefix(content, "-") {
				return nil, fail("NotSupported")
			}
			return nil, fail("BadSyntax")
		}
		if content[:colon] != "pressure" {
			p.active = false
			return nil, nil
		}
		if p.section {
			return nil, &ConfigError{Kind: "DuplicateSection", Line: line, Start: offset, End: offset + colon}
		}
		tail := strings.TrimSpace(content[colon+1:])
		if tail != "" && !strings.HasPrefix(tail, "#") {
			if strings.HasPrefix(tail, "{") || strings.HasPrefix(tail, "[") {
				return nil, fail("NotSupported")
			}
			return nil, fail("BadSyntax")
		}
		p.section = true
		p.active = true
		p.l1 = 0
		p.l2 = 0
		p.parent = ""
		return nil, nil
	}
	if !p.active {
		return nil, nil
	}
	if content == "-" || strings.HasPrefix(content, "- ") {
		return nil, fail("NotSupported")
	}
	if p.pending != nil {
		pending := p.pending
		p.pending = nil
		if p.pendingDeep || indent <= p.l1 {
			if p.pendingDeep && indent > p.l2 {
				return nil, fail("TooDeep")
			}
			return nil, &ConfigError{Kind: "BadSyntax", Line: pending.line, Start: pending.keyStart, End: pending.keyEnd}
		}
	}
	if p.l1 == 0 {
		p.l1 = indent
	}
	if indent < p.l1 {
		return nil, fail("BadSyntax")
	}
	if indent > p.l1 {
		if p.parent == "" {
			return nil, fail("BadSyntax")
		}
		if p.l2 == 0 {
			p.l2 = indent
		}
		if indent > p.l2 {
			return nil, fail("TooDeep")
		}
		if indent < p.l2 {
			return nil, fail("BadSyntax")
		}
	}
	item, block, err := yamlPair(content, line, offset+indent)
	if err != nil {
		return nil, err
	}
	if indent == p.l1 {
		p.l2 = 0
		p.parent = ""
		if block {
			p.parent = item.key
			p.pending = &item
			p.pendingDeep = false
			return nil, nil
		}
	} else {
		item.key = p.parent + "." + item.key
		if block {
			p.pending = &item
			p.pendingDeep = true
			return nil, nil
		}
	}
	return &item, nil
}

// SettingsApplyYAML applies the supported YAML subset atomically, returning its entry count.
// Named sets are selected before coefficients, and deviations after values, regardless of line order.
func SettingsApplyYAML(s *Settings, text string) (int, error) {
	var parser yamlParser
	var items []yamlItem
	seen := map[string]bool{}
	offset := 0
	for n, raw := range strings.SplitAfter(text, "\n") {
		if raw == "" {
			continue
		}
		item, err := parser.parseLine(strings.TrimSuffix(raw, "\n"), n+1, offset)
		offset += len(raw)
		if err != nil {
			return 0, err
		}
		if item == nil {
			continue
		}
		// Validate each item before duplicate detection, as the core does.
		err = applyYAMLItem(new(Settings), *item)
		if err != nil {
			return 0, err
		}
		if seen[item.key] {
			return 0, &ConfigError{Kind: "DuplicateKey", Line: item.line, Start: item.keyStart, End: item.keyEnd}
		}
		seen[item.key] = true
		items = append(items, *item)
	}
	if parser.pending != nil {
		item := parser.pending
		return 0, &ConfigError{Kind: "BadSyntax", Line: item.line, Start: item.keyStart, End: item.keyEnd}
	}
	work := *s
	for pass := 0; pass < 3; pass++ {
		for _, item := range items {
			kind := 1
			if item.key == "constants" || item.key == "constants.set" {
				kind = 0
			} else if strings.HasSuffix(item.key, "_sd") {
				kind = 2
			}
			if kind == pass {
				if err := applyYAMLItem(&work, item); err != nil {
					return 0, err
				}
			}
		}
	}
	*s = work
	return len(items), nil
}

func applyYAMLItem(s *Settings, item yamlItem) error {
	key := item.key
	i, _ := settingIndex(key)
	var err error
	if key == "constants" || key == "constants.set" {
		err = SettingsSetNamed(s, "constants", item.value)
	} else if i >= 0 {
		var v float64
		v, err = settingsNumber(item.value)
		if err == nil {
			err = SettingsSet(s, key, Exact(v))
		}
	} else {
		err = configError("UnknownKey")
	}
	if err != nil {
		ce := err.(*ConfigError)
		ce.Line = item.line
		ce.Start = item.valueStart
		ce.End = item.valueEnd
		if ce.Kind == "UnknownKey" {
			ce.Start = item.keyStart
			ce.End = item.keyEnd
		}
	}
	return err
}
