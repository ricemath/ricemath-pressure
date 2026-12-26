      * Replays spec/config_cases.tsv through the settings calls of the
      * C library (its parser; there is no second parser here).
       IDENTIFICATION DIVISION.
       PROGRAM-ID. TEST-SETTINGS.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT TSV ASSIGN TO "spec/config_cases.tsv"
               ORGANIZATION LINE SEQUENTIAL FILE STATUS IS TSV-STATUS.
       DATA DIVISION.
       FILE SECTION.
       FD TSV.
       01 TSV-LINE PIC X(2000).
       WORKING-STORAGE SECTION.
       COPY "status.cpy".
       COPY "structs.cpy".
       01 TSV-STATUS PIC XX.
       01 TAB-CH PIC X VALUE X"09".
       01 SZ BINARY-DOUBLE UNSIGNED.
       01 BLK-PTR USAGE POINTER.
       01 F-ID PIC X(16).
       01 F-FORM PIC X(16).
       01 F-TEXT PIC X(1000).
       01 F-EXPECT PIC X(64).
       01 F-CHECKS PIC X(600).
       01 TXT PIC X(1000).
       01 TXT-LEN BINARY-DOUBLE UNSIGNED.
       01 I BINARY-LONG.
       01 O BINARY-LONG.
       01 SRC-LEN BINARY-LONG.
       01 RC BINARY-LONG.
       01 APPLIED BINARY-DOUBLE UNSIGNED.
       01 WANT-N BINARY-LONG.
       01 WANT-WORD PIC X(16).
       01 WANT-LINE BINARY-LONG.
       01 WANT-KIND BINARY-LONG.
       01 PTR BINARY-LONG.
       01 ONE-CHECK PIC X(100).
       01 CK-KEY PIC X(64).
       01 CK-REST PIC X(36).
       01 CK-VAL PIC X(30).
       01 CK-SD PIC X(30).
       01 KEY-LEN BINARY-DOUBLE UNSIGNED.
       01 GOT-VAL COMP-2.
       01 GOT-SD COMP-2.
       01 WANT-VAL COMP-2.
       01 WANT-SD COMP-2.
       01 BAD BINARY-LONG.
       01 N-OK BINARY-LONG VALUE 0.
       01 N-FAIL BINARY-LONG VALUE 0.
       PROCEDURE DIVISION.
       MAIN.
           CALL "rm_pressure_settings_size" USING BY REFERENCE SZ
               RETURNING RC
           ALLOCATE SZ CHARACTERS RETURNING BLK-PTR
           OPEN INPUT TSV
           IF TSV-STATUS NOT = "00"
               DISPLAY "cannot open spec/config_cases.tsv"
               MOVE 1 TO RETURN-CODE
               STOP RUN
           END-IF
           PERFORM UNTIL TSV-STATUS NOT = "00"
               READ TSV
               IF TSV-STATUS = "00" AND TSV-LINE(1:1) NOT = "#"
                   PERFORM ONE-CASE
               END-IF
           END-PERFORM
           CLOSE TSV
           DISPLAY "settings: " N-OK " ok, " N-FAIL " failed"
           IF N-FAIL > 0 OR N-OK = 0
               DISPLAY "FAIL test_settings"
               MOVE 1 TO RETURN-CODE
           ELSE
               DISPLAY "PASS test_settings"
           END-IF
           STOP RUN.
       ONE-CASE.
           MOVE SPACES TO F-ID F-FORM F-TEXT F-EXPECT F-CHECKS
           UNSTRING TSV-LINE DELIMITED BY TAB-CH INTO F-ID F-FORM
               F-TEXT F-EXPECT F-CHECKS
           PERFORM UNESCAPE
           MOVE 0 TO BAD
           CALL "rm_pressure_settings_default" USING
               BY VALUE BLK-PTR SZ
               BY REFERENCE PRESSURE-DETAIL
               RETURNING RC
           IF F-FORM(1:4) = "yaml"
               CALL "rm_pressure_settings_apply_yaml" USING
                   BY VALUE BLK-PTR
                   BY REFERENCE TXT
                   BY VALUE TXT-LEN
                   BY REFERENCE APPLIED PRESSURE-DETAIL
                   RETURNING RC
           ELSE
               CALL "rm_pressure_settings_apply_env_text" USING
                   BY VALUE BLK-PTR
                   BY REFERENCE TXT
                   BY VALUE TXT-LEN
                   BY REFERENCE APPLIED PRESSURE-DETAIL
                   RETURNING RC
           END-IF
           MOVE SPACES TO WANT-WORD
           UNSTRING F-EXPECT DELIMITED BY SPACE INTO WANT-WORD CK-VAL
           IF WANT-WORD = "ok"
               COMPUTE WANT-N = FUNCTION NUMVAL(CK-VAL)
               IF RC NOT = 0 OR APPLIED NOT = WANT-N
                   MOVE 1 TO BAD
               END-IF
           ELSE
               MOVE SPACES TO CK-SD
               UNSTRING F-EXPECT DELIMITED BY SPACE INTO WANT-WORD
                   CK-VAL CK-SD
               PERFORM KIND-OF
               COMPUTE WANT-LINE = FUNCTION NUMVAL(CK-SD)
               IF RC NOT = WANT-KIND
                   OR PRESSURE-DETAIL-LINE NOT = WANT-LINE
                   MOVE 1 TO BAD
               END-IF
           END-IF
           IF BAD = 0
               PERFORM CHECK-VALUES
           END-IF
           IF BAD = 0
               ADD 1 TO N-OK
           ELSE
               ADD 1 TO N-FAIL
               DISPLAY "FAIL " F-ID " status " RC
           END-IF.
       KIND-OF.
           MOVE CK-VAL TO WANT-WORD
           EVALUATE FUNCTION TRIM(WANT-WORD)
             WHEN "UnknownKey"
               MOVE PRESSURE-CFG-UNKNOWN-KEY TO WANT-KIND
             WHEN "UnknownSet"
               MOVE PRESSURE-CFG-UNKNOWN-SET TO WANT-KIND
             WHEN "BadNumber"
               MOVE PRESSURE-CFG-BAD-NUMBER TO WANT-KIND
             WHEN "OutOfRange"
               MOVE PRESSURE-CFG-OUT-OF-RANGE TO WANT-KIND
             WHEN "NegativeStdDev"
               MOVE PRESSURE-CFG-NEGATIVE-STD-DEV TO WANT-KIND
             WHEN "BadSyntax"
               MOVE PRESSURE-CFG-BAD-SYNTAX TO WANT-KIND
             WHEN "TooDeep"
               MOVE PRESSURE-CFG-TOO-DEEP TO WANT-KIND
             WHEN "DuplicateKey"
               MOVE PRESSURE-CFG-DUPLICATE-KEY TO WANT-KIND
             WHEN "DuplicateSection"
               MOVE PRESSURE-CFG-DUPLICATE-SECTION TO WANT-KIND
             WHEN "NotSupported"
               MOVE PRESSURE-CFG-NOT-SUPPORTED TO WANT-KIND
             WHEN OTHER MOVE -1 TO WANT-KIND
           END-EVALUATE.
       UNESCAPE.
           MOVE SPACES TO TXT
           MOVE 0 TO O
           COMPUTE SRC-LEN = FUNCTION LENGTH(
               FUNCTION TRIM(F-TEXT TRAILING))
           MOVE 1 TO I
           PERFORM UNTIL I > SRC-LEN
               ADD 1 TO O
               IF F-TEXT(I:1) = "\" AND I < SRC-LEN
                   ADD 1 TO I
                   EVALUATE F-TEXT(I:1)
                     WHEN "n" MOVE X"0A" TO TXT(O:1)
                     WHEN "r" MOVE X"0D" TO TXT(O:1)
                     WHEN "t" MOVE X"09" TO TXT(O:1)
                     WHEN OTHER MOVE "\" TO TXT(O:1)
                   END-EVALUATE
               ELSE
                   MOVE F-TEXT(I:1) TO TXT(O:1)
               END-IF
               ADD 1 TO I
           END-PERFORM
           MOVE O TO TXT-LEN.
       CHECK-VALUES.
           MOVE 1 TO PTR
           IF F-CHECKS = SPACES
               EXIT PARAGRAPH
           END-IF
           PERFORM UNTIL PTR > 600 OR F-CHECKS(PTR:) = SPACES
               MOVE SPACES TO ONE-CHECK CK-KEY CK-REST CK-VAL CK-SD
               UNSTRING F-CHECKS DELIMITED BY ";" INTO ONE-CHECK
                   WITH POINTER PTR
               UNSTRING ONE-CHECK DELIMITED BY "=" INTO CK-KEY CK-REST
               UNSTRING CK-REST DELIMITED BY SPACE INTO CK-VAL CK-SD
               COMPUTE KEY-LEN = FUNCTION LENGTH(FUNCTION TRIM(CK-KEY))
               CALL "rm_pressure_settings_get" USING
                   BY VALUE BLK-PTR
                   BY REFERENCE CK-KEY
                   BY VALUE KEY-LEN
                   BY REFERENCE PRESSURE-MEASURED PRESSURE-DETAIL
                   RETURNING RC
               MOVE PRESSURE-MEASURED-VALUE TO GOT-VAL
               MOVE PRESSURE-MEASURED-STD-DEV TO GOT-SD
               COMPUTE WANT-VAL = FUNCTION NUMVAL-F(CK-VAL)
               COMPUTE WANT-SD = FUNCTION NUMVAL-F(CK-SD)
               IF RC NOT = 0
                   OR FUNCTION ABS(GOT-VAL - WANT-VAL) >
                      1.0E-12 * FUNCTION ABS(WANT-VAL)
                   OR FUNCTION ABS(GOT-SD - WANT-SD) >
                      1.0E-12 * FUNCTION ABS(WANT-SD)
                   MOVE 1 TO BAD
               END-IF
           END-PERFORM.
