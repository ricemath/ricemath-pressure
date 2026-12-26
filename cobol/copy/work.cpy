      * Working storage for the arguments of a plain call.
       01 FN-NAME PIC X(48).
       01 IN-TABLE.
           05 IN-VAL COMP-2 OCCURS 12 TIMES.
       01 OUT-VAL COMP-2.
       01 RC BINARY-LONG.
       01 HANDLED BINARY-LONG VALUE 0.
