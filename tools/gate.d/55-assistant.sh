step "Assistant: descriptions, examples and word search (self-test)"
PYTHONPATH=python python3 tools/check_assistant.py pyrmathpressure --self-test
step "Assistant: descriptions, examples and word search"
PYTHONPATH=python python3 tools/check_assistant.py pyrmathpressure
PYTHONPATH=python python3 python/tests/test_assistant_package.py
