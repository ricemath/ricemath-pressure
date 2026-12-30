step "Languages: each function of the C header, header and library names, C page programs"
python3 -I tools/check_language_functions.py --self-test
python3 -I tools/check_language_functions.py
python3 -I tools/check_language_functions.py --exports target/debug/libricemath_pressure_capi.so
python3 -I tools/check_c_page.py target/debug/libricemath_pressure_capi.a
