package pressure

import (
	"fmt"
	"hash/fnv"
	"math"
	"strconv"
	"strings"
)

// Settings holds a private copy of the physical constants. Use SettingsDefault.
// The vessel and piping formulas currently use no setting.
type Settings struct {
	values [6]Measured
	setKey string
}

// SettingInfo describes a setting, its SI unit and its citation.
type SettingInfo struct {
	Key, Unit, Citation, Locator, Text string
	Exact                              bool
}

// ConfigError reports the kind, one-based line (zero for direct calls), and byte span.
type ConfigError struct {
	Kind             string
	Line, Start, End int
}

func (e *ConfigError) Error() string { return fmt.Sprintf("line %d: %s", e.Line, e.Kind) }

func configError(kind string) error { return &ConfigError{Kind: kind} }

// SettingsInfoCount returns the number of entries in spec/settings.tsv.
func SettingsInfoCount() int { return len(settingsMetadata) }

// SettingsInfo returns one metadata entry; index starts at zero.
func SettingsInfo(index int) (SettingInfo, error) {
	if index < 0 || index >= SettingsInfoCount() {
		return SettingInfo{}, configError("OutOfRange")
	}
	return settingsMetadata[index], nil
}

func settingIndex(key string) (int, bool) {
	sd := strings.HasSuffix(key, "_sd")
	base := strings.TrimSuffix(key, "_sd")
	for i, name := range constantNames {
		if base == "constants."+name {
			return i, sd
		}
	}
	return -1, sd
}

// SettingsGet reads a numeric key; a key ending in _sd reads its standard deviation.
func SettingsGet(s Settings, key string) (Measured, error) {
	i, sd := settingIndex(key)
	if i < 0 {
		return Measured{}, configError("UnknownKey")
	}
	if sd {
		return Exact(s.values[i].StdDev), nil
	}
	return s.values[i], nil
}

// SettingsSet sets a measured number, or the standard deviation for an _sd key.
// An error leaves the settings unchanged.
func SettingsSet(s *Settings, key string, value Measured) error {
	i, sd := settingIndex(key)
	if i < 0 {
		return configError("UnknownKey")
	}
	if sd {
		if math.IsNaN(value.Value) || value.Value < 0 {
			return configError("NegativeStdDev")
		}
		if math.IsInf(value.Value, 0) {
			return configError("OutOfRange")
		}
		s.values[i].StdDev = value.Value
		return nil
	}
	if math.IsNaN(value.Value) || math.IsInf(value.Value, 0) || value.Value <= 0 {
		return configError("OutOfRange")
	}
	if math.IsNaN(value.StdDev) || math.IsInf(value.StdDev, 0) || value.StdDev < 0 {
		return configError("NegativeStdDev")
	}
	s.values[i] = value
	return nil
}

func fraction(num, den int64) (float64, error) {
	const bound = 1 << 53
	if den < 1 || den > bound || num < -bound || num > bound {
		return 0, configError("BadNumber")
	}
	return float64(num) / float64(den), nil
}

// SettingsSetFraction sets an exact num/den; integers must be at most 2^53 in magnitude.
func SettingsSetFraction(s *Settings, key string, num, den int64) error {
	v, err := fraction(num, den)
	if err != nil {
		return err
	}
	return SettingsSet(s, key, Exact(v))
}

// SettingsSetNamed selects the codata2022 constants, replacing the whole set.
func SettingsSetNamed(s *Settings, key, setKey string) error {
	if key != "constants" {
		return configError("UnknownKey")
	}
	if setKey != "codata2022" {
		return configError("UnknownSet")
	}
	*s = SettingsDefault()
	return nil
}

// SettingsValidate checks that all constants are finite and positive, with finite nonnegative deviations.
func SettingsValidate(s Settings) error {
	for _, m := range s.values {
		if math.IsNaN(m.Value) || math.IsInf(m.Value, 0) || m.Value <= 0 {
			return configError("OutOfRange")
		}
		if math.IsNaN(m.StdDev) || math.IsInf(m.StdDev, 0) || m.StdDev < 0 {
			return configError("NegativeStdDev")
		}
	}
	return nil
}

func settingsNumber(text string) (float64, error) {
	if strings.Contains(text, "/") {
		parts := strings.Split(text, "/")
		if len(parts) != 2 {
			return 0, configError("BadNumber")
		}
		for i, p := range parts {
			if i == 0 {
				p = strings.TrimPrefix(strings.TrimPrefix(p, "+"), "-")
			}
			if p == "" {
				return 0, configError("BadNumber")
			}
			for _, c := range p {
				if c < '0' || c > '9' {
					return 0, configError("BadNumber")
				}
			}
		}
		n, e1 := strconv.ParseInt(parts[0], 10, 64)
		d, e2 := strconv.ParseInt(parts[1], 10, 64)
		if e1 != nil || e2 != nil {
			return 0, configError("BadNumber")
		}
		return fraction(n, d)
	}
	// Rust decimal input does not accept Go's hexadecimal numbers or digit separators.
	for _, c := range text {
		if !strings.ContainsRune("0123456789eE+.-", c) {
			return 0, configError("BadNumber")
		}
	}
	v, err := strconv.ParseFloat(text, 64)
	if err != nil || math.IsNaN(v) || math.IsInf(v, 0) {
		return 0, configError("BadNumber")
	}
	return v, nil
}

func writtenNumber(value float64, exact bool) string {
	if exact && !math.IsNaN(value) && !math.IsInf(value, 0) && math.Trunc(value) != value {
		mantissa := strings.Split(strconv.FormatFloat(value, 'e', -1, 64), "e")[0]
		digits := 0
		for _, c := range mantissa {
			if c >= '0' && c <= '9' {
				digits++
			}
		}
		if digits > 15 {
			for q := int64(2); q <= 100000; q++ {
				p := math.Round(value * float64(q))
				if math.Abs(p) >= 9e15 {
					break
				}
				if p/float64(q) == value {
					return strconv.FormatInt(int64(p), 10) + "/" + strconv.FormatInt(q, 10)
				}
			}
		}
	}
	// Rust Display writes the shortest roundtripping number without an exponent.
	return strconv.FormatFloat(value, 'f', -1, 64)
}

// SettingsYAML returns the full settings text, including citation keys.
func SettingsYAML(s Settings) string {
	var out strings.Builder
	fmt.Fprintf(&out, "pressure:\n  constants:  # %s\n    set: %s  # %s\n", s.setKey, s.setKey, s.setKey)
	for i, name := range constantNames {
		m := s.values[i]
		fmt.Fprintf(&out, "    %s: %s  # %s\n", name, writtenNumber(m.Value, m.StdDev == 0), s.setKey)
		if m.StdDev != 0 {
			fmt.Fprintf(&out, "    %s_sd: %s  # %s\n", name, writtenNumber(m.StdDev, false), s.setKey)
		}
	}
	return out.String()
}

// SettingsFingerprint is FNV-1a (64 bit) of SettingsYAML; it is not a security hash.
func SettingsFingerprint(s Settings) uint64 {
	h := fnv.New64a()
	_, _ = h.Write([]byte(SettingsYAML(s)))
	return h.Sum64()
}
