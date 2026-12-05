MODULE AOC2026Day5;
  IMPORT Texts, Oberon, U := AOCUtils, UT := UTHash, Log := SystemLog;

  TYPE Buttons = ARRAY 9, 5 OF CHAR;

  VAR W: Texts.Writer;

  PROCEDURE parse(VAR b: Buttons; VAR n: INTEGER);
    VAR S!: Texts.Scanner;
      ch: CHAR; i: INTEGER;
  BEGIN Texts.OpenScanner(S, Oberon.Par.text, Oberon.Par.pos);
    REPEAT Texts.Read(S, ch) UNTIL ch = Texts.CR;
    Texts.Read(S, ch); n := 0;
    WHILE ch = "[" DO Texts.Read(S, ch); i := 0;
      WHILE ch # "]" DO b[n, i] := ch; Texts.Read(S, ch); INC(i) END; b[n, i] := 0X;
(*      Log.DebugString("button", b[n]);*)
      Texts.Read(S, ch); INC(n);
      WHILE ch = " " DO Texts.Read(S, ch) END
    END
  END parse;

  PROCEDURE apply(but: ARRAY OF CHAR; nb: INTEGER): INTEGER;
    VAR r: INTEGER; op: CHAR; dgts: ARRAY 10 OF CHAR; i: INTEGER;
  BEGIN r := nb; op := but[0];
    IF but[1] = "-" THEN U.toString(r, dgts);
(*Log.DebugChar("op", op); Log.DebugChar("but[3]", but[3]); 
Log.DebugString("dgts", dgts);*)
      i := 0; WHILE dgts[i] # 0X DO IF dgts[i] = op THEN dgts[i] := but[3] END; INC(i) END;
      r := U.toInt(dgts)
    ELSIF (op >= "0") & (op <= "9") THEN r := nb*10 + ORD(op) - ORD("0")
    ELSIF op = "*" THEN r := r*(ORD(but[1]) - ORD("0"))
    ELSIF op = "/" THEN r := r DIV (ORD(but[1]) - ORD("0"))
    ELSIF op = "o" THEN U.baseToString(r, 8, dgts); r := U.toInt(dgts)
    ELSIF op = "b" THEN U.toString(r, dgts);
      i := 0; WHILE dgts[i] # 0X DO INC(i) END; dgts[i-1] := 0X;
      r := U.toInt(dgts)
    ELSE Log.DebugString("unknown", but); ASSERT(FALSE)
    END
(*    ; Log.DebugString("button ", but); Log.DebugInt("arg", nb, 1); Log.DebugInt("res", r, 1)*)
    RETURN r
  END apply;

  PROCEDURE sumNumbers(b: Buttons; n: INTEGER): INTEGER;
  VAR nm: ARRAY 100 OF SET;
    s, i, j, k, nb1, nb2, nb3: INTEGER;
  BEGIN CLEAR(nm);
(*IF ~U.In(0, nm) THEN Log.DebugInt("new", 0, 1) END;*)
    U.Incl(nm, 0);
    FOR i := 0 TO n-1 DO nb1 := apply(b[i], 0); (*first button press*)
(*IF ~U.In(nb1, nm) THEN Log.DebugInt("new", nb1, 1) END;*)
      U.Incl(nm, nb1);
      FOR j := 0 TO n-1 DO nb2 := apply(b[j], nb1); (*second button press*)
(*IF ~U.In(nb2, nm) THEN Log.DebugInt("new", nb2, 1) END;*)
        U.Incl(nm, nb2);
        FOR k := 0 TO n-1 DO nb3 := apply(b[k], nb2); (*third button press*)
(*IF ~U.In(nb3, nm) THEN Log.DebugInt("new", nb3, 1) END;*)
          U.Incl(nm, nb3)
        END
      END
    END;
    s := 0; FOR i := 0 TO 100*32 -1 DO IF U.In(i, nm) THEN INC(s, i) END END
    RETURN s
  END  sumNumbers;

  PROCEDURE part1*;
    VAR b: Buttons; n: INTEGER;
  BEGIN parse(b, n);
    Texts.WriteString(W, "Partie 1: sum of numbers = "); Texts.WriteInt(W, sumNumbers(b, n), 1); Texts.WriteLn(W);
    Texts.Append(Oberon.Log, W.buf)
  END part1;

  PROCEDURE part2*;
    VAR b: Buttons; n: INTEGER;
      done, todo: ARRAY (10000+31) DIV 32 OF SET;
      step, new, s, i, j, nb: INTEGER;
  BEGIN parse(b, n);
    CLEAR(done); CLEAR(todo); step := 0; U.Incl(todo, 0);
    REPEAT INC(step); LED(step); new := 0;
      FOR i := 0 TO 9999 DO
        IF U.In(i, todo) THEN
          FOR j := 0 TO n-1 DO nb := apply(b[j], i);
            IF (nb < 10000) & ~U.In(nb, done) THEN U.Incl(todo, nb); INC(new) END
          END; U.Incl(done, i)
        END
      END
    UNTIL new = 0;
    s := 0; FOR i := 0 TO 9999 DO IF U.In(i, done) THEN INC(s, i) END END;
    Texts.WriteString(W, "Partie 2: sum of numbers = "); Texts.WriteInt(W, s, 1); Texts.WriteLn(W);
    Texts.Append(Oberon.Log, W.buf)
  END part2;

BEGIN Texts.OpenWriter(W)
END AOC2026Day5.

Oberon.Batch
  OM4P.Compile AOC2026Day5.Mod/s~
  System.Free AOC2026Day5 AOCUtils~
~

Partie 1: sum of numbers = 4268
AOC2026Day5.part1
Partie 2: sum of numbers = 35332647
AOC2026Day5.part2
[9] [*9] [/2] [1->9] [oct] [bksp]
~

Partie 1: sum of numbers = 22644
AOC2026Day5.part1
Partie 2: sum of numbers = 39659180
AOC2026Day5.part2
[oct] [1->9] [*9] [*5] [/3] [6] [bksp] [9] [0->2]
~

OM4Tool.DecObj AOC2026Day5.m4c

OM4L.LinkEF System AOC2026Day5~
OM4X.LoadEF AOC2026Day5.efb OM4L.CompareEF AOC2026Day5.efb
