      * Coverage: each function of capi/include/ricemath_pressure.h is in
      * cobol/generated/functions.txt (same order) and each _u function has
      * a wrapper in cobol/generated/uncertain.txt. Fails when the header
      * holds no function.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. TEST-COVERAGE.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT HDR ASSIGN TO "capi/include/ricemath_pressure.h"
               ORGANIZATION LINE SEQUENTIAL FILE STATUS IS HS.
           SELECT LST ASSIGN TO "cobol/generated/functions.txt"
               ORGANIZATION LINE SEQUENTIAL FILE STATUS IS LS.
           SELECT UNC ASSIGN TO "cobol/generated/uncertain.txt"
               ORGANIZATION LINE SEQUENTIAL FILE STATUS IS US.
       DATA DIVISION.
       FILE SECTION.
       FD HDR.
       01 HDR-LINE PIC X(1500).
       FD LST.
       01 LST-LINE PIC X(100).
       FD UNC.
       01 UNC-LINE PIC X(100).
       WORKING-STORAGE SECTION.
       01 HS PIC XX.
       01 LS PIC XX.
       01 US PIC XX.
       01 NAME PIC X(100).
       01 REST PIC X(1500).
       01 BARE PIC X(100).
       01 N-HDR BINARY-LONG VALUE 0.
       01 N-U BINARY-LONG VALUE 0.
       01 N-FAIL BINARY-LONG VALUE 0.
       01 UNC-LEFT BINARY-LONG VALUE 0.
       01 L BINARY-LONG.
       PROCEDURE DIVISION.
       MAIN.
           OPEN INPUT HDR LST UNC
           IF HS NOT = "00" OR LS NOT = "00" OR US NOT = "00"
               DISPLAY "cannot open a coverage file"
               MOVE 1 TO RETURN-CODE
               STOP RUN
           END-IF
           READ UNC
           PERFORM UNTIL HS NOT = "00"
               READ HDR
               IF HS = "00" AND HDR-LINE(1:20) = "int32_t rm_pressure_"
                   PERFORM ONE-FUNCTION
               END-IF
           END-PERFORM
           READ LST
           IF LS = "00"
               ADD 1 TO N-FAIL
               DISPLAY "functions.txt has an extra function"
           END-IF
           DISPLAY "coverage: " N-HDR " functions, " N-U
               " uncertain, " N-FAIL " failed"
           IF N-HDR = 0 OR N-FAIL > 0
               DISPLAY "FAIL test_coverage"
               MOVE 1 TO RETURN-CODE
           ELSE
               DISPLAY "PASS test_coverage"
           END-IF
           CLOSE HDR LST UNC
           STOP RUN.
       ONE-FUNCTION.
           ADD 1 TO N-HDR
           MOVE SPACES TO NAME REST
           UNSTRING HDR-LINE(9:) DELIMITED BY "(" INTO NAME REST
           READ LST
           IF LS NOT = "00" OR LST-LINE NOT = NAME
               ADD 1 TO N-FAIL
               DISPLAY "missing or out of order: " FUNCTION TRIM(NAME)
           END-IF
           COMPUTE L = FUNCTION LENGTH(FUNCTION TRIM(NAME))
           IF L > 2 AND NAME(L - 1:2) = "_u"
               ADD 1 TO N-U
               MOVE SPACES TO BARE
               MOVE NAME(13:) TO BARE
               IF US NOT = "00" OR UNC-LINE NOT = BARE
                   ADD 1 TO N-FAIL
                   DISPLAY "no wrapper: " FUNCTION TRIM(NAME)
               END-IF
               READ UNC
           END-IF.
