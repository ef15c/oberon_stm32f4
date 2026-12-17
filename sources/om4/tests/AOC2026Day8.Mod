MODULE AOC2026Day8;
  IMPORT Texts, Oberon, U := AOCUtils, Log := SystemLog;

  CONST
    Part2Shift = 100000000000000L; (* 10^14; fits in 64-bit LONGINT *)

  VAR W: Texts.Writer;

  PROCEDURE parse(VAR seed: ARRAY OF CHAR; VAR start, length: INTEGER);
    VAR S!: Texts.Scanner;
  BEGIN Texts.OpenScanner(S, Oberon.Par.text, Oberon.Par.pos); Texts.Scan(S);
    WHILE S.class # Texts.Char DO Texts.Scan(S) END;
    ASSERT((S.class = Texts.Char) & (S.c = ":")); Texts.Scan(S);
    ASSERT(S.class = Texts.Name); U.CopyString(seed, S.s, 0); Texts.Scan(S);
    WHILE S.class # Texts.Char DO Texts.Scan(S) END;
    ASSERT((S.class = Texts.Char) & (S.c = ":")); Texts.Scan(S);
    ASSERT(S.class = Texts.Int); start := S.i; Texts.Scan(S);
    WHILE S.class # Texts.Char DO Texts.Scan(S) END;
    ASSERT((S.class = Texts.Char) & (S.c = ":")); Texts.Scan(S);
    ASSERT(S.class = Texts.Int); length := S.i; Texts.Scan(S)
  END parse;

  PROCEDURE part1*;
    VAR string: ARRAY 2000 OF CHAR; start, length: INTEGER;
      step, sel, stl, i: INTEGER;
      password: ARRAY 17 OF CHAR;
  BEGIN parse(string, start, length); step := 0;
    sel := 0; WHILE string[sel] # 0X DO INC(sel) END; stl := sel;
    REPEAT
      FOR i := 2*step TO step BY -1 DO string[stl] := string[i]; INC(stl) END; string[stl] := 0X;
      INC(step);
    UNTIL stl >= start + length; string[stl] := 0X;
    FOR i := 0 TO length-1 DO password[i] := string[start + i - 1] END; password[length] := 0X;
    Texts.WriteString(W, "Partie 1: password = "); Texts.WriteString(W, password);
    Texts.WriteLn(W);
    Texts.Append(Oberon.Log, W.buf)
  END part1;

  (* Integer square root: returns floor(sqrt(n)) for n >= 0 *)
  PROCEDURE ISqrt(n: LONGINT): LONGINT;
  VAR x, y: LONGINT;
  BEGIN
    IF n <= 0 THEN x := 0
    ELSE x := n;
      y := (x + 1) DIV 2;
      WHILE y < x DO
        x := y;
        y := (x + n DIV x) DIV 2
      END
    END
    RETURN x
  END ISqrt;

  (* Resolves the character at 0-based LONGINT index pos in the extended string *)
  PROCEDURE LetterAt(seed: ARRAY OF CHAR; pos: LONGINT): CHAR;
  VAR seedLen, t, k, prevTri, offset: LONGINT;
  BEGIN seedLen := 0; WHILE seed[seedLen] # 0X DO INC(seedLen) END;
    WHILE pos >= seedLen DO
      t := pos - seedLen;
      (* Find step k >= 1 where (k-1)*k DIV 2 <= t < k*(k+1) DIV 2 *)
      k := (ISqrt(8L * t + 1) - 1) DIV 2 + 1;
      prevTri := ((k - 1) * k) DIV 2;
      offset := t - prevTri;
      (* Map reversed slice [k-1 .. 2k-2] back to its source index *)
      pos := (2 * k - 2) - offset
    END;
    RETURN seed[pos]
  END LetterAt;

  (* Computes the password given the seed, 1-based start, and length *)
  PROCEDURE SolvePart2*(seed: ARRAY OF CHAR; start1Based: INTEGER; passLen: INTEGER;
                      VAR result: ARRAY OF CHAR);
  VAR
    i: INTEGER;
    start0Based: LONGINT;
  BEGIN
    start0Based := Part2Shift + (start1Based - 1);
    FOR i := 0 TO passLen - 1 DO
      result[i] := LetterAt(seed, start0Based + i)
    END;
    result[passLen] := 0X
  END SolvePart2;

  PROCEDURE part2*;
  VAR seed: ARRAY 64 OF CHAR;
    password: ARRAY 32 OF CHAR;
    start, length: INTEGER;
  BEGIN parse(seed, start, length);
    SolvePart2(seed, start, length, password);
    Texts.WriteString(W, "Partie 2: password = "); Texts.WriteString(W, password);
    Texts.WriteLn(W);
    Texts.Append(Oberon.Log, W.buf)
  END part2;

BEGIN Texts.OpenWriter(W)
END AOC2026Day8.

Oberon.Batch
  OM4P.Compile AOC2026Day8.Mod/s~
  System.Free AOC2026Day8~
~

Partie 1: password = dceacbed
AOC2026Day8.part1
Partie 2: password = edebcaac
AOC2026Day8.part2
Seed: abcde
Password start: 60
Password length: 8
~

Partie 1: password = ktwbdknvwtcdktwb
AOC2026Day8.part1
Partie 2: password = dctnvwwtkdctnvdb
AOC2026Day8.part2
Seed: nctkdbwv
Password start: 1313
Password length: 16
~

OM4Tool.DecObj AOC2026Day8.m4c

OM4L.LinkEF System AOC2026Day8~
OM4X.LoadEF AOC2026Day8.efb OM4L.CompareEF AOC2026Day8.efb
