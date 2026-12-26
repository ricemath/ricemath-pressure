      * Replays the reference rows of tests/data/*.tsv (read in place) through
      * CALL "rm_pressure_...". Run from the repository root.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. TEST-REPLAY.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT TSV ASSIGN TO DYNAMIC TSV-PATH
               ORGANIZATION LINE SEQUENTIAL FILE STATUS IS TSV-STATUS.
       DATA DIVISION.
       FILE SECTION.
       FD TSV.
       01 TSV-LINE PIC X(4000).
       WORKING-STORAGE SECTION.
       COPY "status.cpy".
       COPY "structs.cpy".
       COPY "work.cpy".
       01 TSV-PATH PIC X(64).
       01 TSV-STATUS PIC XX.
       01 FILE-NO BINARY-LONG.
       01 F-CASE PIC X(64).
       01 F-OPT PIC X(64).
       01 F-INPUTS PIC X(800).
       01 F-OUT PIC X(64).
       01 F-VALUE PIC X(100).
       01 F-REST PIC X(3000).
       01 IN-TXT PIC X(100) OCCURS 12 TIMES.
       01 N-IN BINARY-LONG.
       01 K BINARY-LONG.
       01 PTR BINARY-LONG.
       01 TAB-CH PIC X VALUE X"09".
       01 EXPECT COMP-2.
       01 DIFF COMP-2.
       01 LIMIT-V COMP-2.
       01 MANT PIC X(30).
       01 EXP-TXT PIC X(20).
       01 NUM-TXT PIC X(60).
       01 N-OK BINARY-LONG VALUE 0.
       01 N-SKIP BINARY-LONG VALUE 0.
       01 N-FAIL BINARY-LONG VALUE 0.
       01 N-LINE BINARY-LONG VALUE 0.
       PROCEDURE DIVISION.
       MAIN.
           PERFORM VARYING FILE-NO FROM 1 BY 1 UNTIL FILE-NO > 4
               EVALUATE FILE-NO
                 WHEN 1 MOVE "tests/data/cylinder.tsv" TO TSV-PATH
                 WHEN 2 MOVE "tests/data/external.tsv" TO TSV-PATH
                 WHEN 3 MOVE "tests/data/piping.tsv" TO TSV-PATH
                 WHEN 4 MOVE "tests/data/thickness.tsv" TO TSV-PATH
               END-EVALUATE
               PERFORM READ-FILE
           END-PERFORM
           DISPLAY "replay: " N-OK " ok, " N-SKIP " skipped, "
               N-FAIL " failed"
           IF N-FAIL > 0 OR N-OK = 0
               DISPLAY "FAIL test_replay"
               MOVE 1 TO RETURN-CODE
           ELSE
               DISPLAY "PASS test_replay"
           END-IF
           STOP RUN.
       READ-FILE.
           OPEN INPUT TSV
           IF TSV-STATUS NOT = "00"
               DISPLAY "cannot open " TSV-PATH
               MOVE 1 TO RETURN-CODE
               STOP RUN
           END-IF
           READ TSV
           PERFORM UNTIL TSV-STATUS NOT = "00"
               READ TSV
               IF TSV-STATUS = "00"
                   PERFORM ONE-ROW
               END-IF
           END-PERFORM
           CLOSE TSV.
       ONE-ROW.
           ADD 1 TO N-LINE
           MOVE SPACES TO FN-NAME F-INPUTS
           UNSTRING TSV-LINE DELIMITED BY TAB-CH INTO FN-NAME F-CASE
               F-OPT F-INPUTS F-OUT F-VALUE F-REST
           MOVE 0 TO HANDLED
           IF F-OPT NOT = "-"
               ADD 1 TO N-SKIP
               EXIT PARAGRAPH
           END-IF
           MOVE 1 TO PTR
           MOVE 0 TO N-IN
           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 12
               MOVE SPACES TO IN-TXT(K)
               MOVE 0 TO IN-VAL(K)
           END-PERFORM
           PERFORM VARYING K FROM 1 BY 1
               UNTIL K > 12 OR PTR > 800
               UNSTRING F-INPUTS DELIMITED BY ";" OR SPACE
                   INTO IN-TXT(K) WITH POINTER PTR
               IF IN-TXT(K) NOT = SPACES
                   ADD 1 TO N-IN
                   COMPUTE IN-VAL(K) = FUNCTION NUMVAL-F(IN-TXT(K))
               END-IF
           END-PERFORM
           COPY "dispatch.cpy".
           IF HANDLED = 0
               ADD 1 TO N-SKIP
               EXIT PARAGRAPH
           END-IF
      * NUMVAL-F reads at most 30 mantissa digits: cut the long mantissa.
           MOVE SPACES TO MANT EXP-TXT NUM-TXT
           UNSTRING F-VALUE DELIMITED BY "e" INTO MANT EXP-TXT
           IF EXP-TXT = SPACES
               MOVE MANT TO NUM-TXT
           ELSE
               STRING MANT DELIMITED BY SPACE "E" DELIMITED BY SIZE
                   EXP-TXT DELIMITED BY SPACE INTO NUM-TXT
           END-IF
           COMPUTE EXPECT = FUNCTION NUMVAL-F(NUM-TXT)
           IF RC NOT = 0
               ADD 1 TO N-FAIL
               DISPLAY "FAIL " FUNCTION TRIM(FN-NAME) " status " RC
               EXIT PARAGRAPH
           END-IF
           COMPUTE DIFF = FUNCTION ABS(OUT-VAL - EXPECT)
           COMPUTE LIMIT-V = 1.0E-9 * FUNCTION ABS(EXPECT) + 1.0E-30
           IF DIFF > LIMIT-V
               ADD 1 TO N-FAIL
               DISPLAY "FAIL " FUNCTION TRIM(FN-NAME) " " F-CASE
                   " got " OUT-VAL " want " EXPECT
           ELSE
               ADD 1 TO N-OK
           END-IF.
