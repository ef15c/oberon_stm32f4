MODULE AOC2026Day2;
  IMPORT Texts, Oberon, U := AOCUtils, UT := UTHash, Log := SystemLog;

  VAR W: Texts.Writer;
    d: INTEGER;
    c: ARRAY 6 OF INTEGER;

  PROCEDURE moveToNext(wp: INTEGER);
    VAR cwp, s: INTEGER;
  BEGIN cwp := d MOD 6; s := wp - cwp;
    IF s <= 0 THEN INC(s, 6) END;
    INC(d, s)
  END moveToNext;

  PROCEDURE parse1;
    VAR S!: Texts.Scanner; ch: CHAR;
  BEGIN Texts.OpenScanner(S, Oberon.Par.text, Oberon.Par.pos);
    d := 0;
    REPEAT Texts.Read(S, ch) UNTIL ch # Texts.CR;
    WHILE (ch >= "b") & (ch <= "y") DO
      IF ch = "r" THEN moveToNext(0)
      ELSIF ch = "o" THEN moveToNext(1)
      ELSIF ch = "y" THEN moveToNext(2)
      ELSIF ch = "g" THEN moveToNext(3)
      ELSIF ch = "b" THEN moveToNext(4)
      ELSE ASSERT(ch = "v"); moveToNext(5)
      END;
      Texts.Read(S, ch)
    END
  END parse1;

  PROCEDURE part1*;
  BEGIN parse1;
    Texts.WriteString(W, "Partie 1: distance = "); Texts.WriteInt(W, d, 1); Texts.WriteLn(W);
    Texts.Append(Oberon.Log, W.buf)
  END part1;

  PROCEDURE parse2;
    VAR S!: Texts.Scanner; ch: CHAR;
  BEGIN Texts.OpenScanner(S, Oberon.Par.text, Oberon.Par.pos);
    CLEAR(c);
    REPEAT Texts.Read(S, ch) UNTIL ch # Texts.CR;
    WHILE (ch >= "b") & (ch <= "y") DO
      IF ch = "r" THEN INC(c[0])
      ELSIF ch = "o" THEN INC(c[1])
      ELSIF ch = "y" THEN INC(c[2])
      ELSIF ch = "g" THEN INC(c[3])
      ELSIF ch = "b" THEN INC(c[4])
      ELSE ASSERT(ch = "v"); INC(c[5])
      END;
      Texts.Read(S, ch)
    END
  END parse2;

  PROCEDURE part2*;
    VAR i, cwp, s: INTEGER;
  BEGIN parse2;
    d := c[0]*6;
    FOR i := 5 TO 1 BY -1 DO
      IF c[i] > 0 THEN cwp := d MOD 6; s := i - cwp; IF s <= 0 THEN INC(s, 6) END;
        INC(d, s + (c[i] - 1)*6)
      END
    END;
    Texts.WriteString(W, "Partie 2: distance max = "); Texts.WriteInt(W, d, 1); Texts.WriteLn(W);
    Texts.Append(Oberon.Log, W.buf)
  END part2;

BEGIN Texts.OpenWriter(W)
END AOC2026Day2.

Oberon.Batch
  OM4P.Compile AOC2026Day2.Mod/s~
  System.Free AOC2026Day2 AOCUtils~
~


Partie 1: distance = 16
AOC2026Day2.part1
Partie 2: distance max = 25
AOC2026Day2.part2
obbvb
~
Partie 1: distance = 11
AOC2026Day2.part1
Partie 2: distance max = 31
AOC2026Day2.part2
roygbv
~
Partie 1: distance = 30
AOC2026Day2.part1
Partie 2: distance max = 31
AOC2026Day2.part2
vbgyor
~
Partie 1: distance = 35
AOC2026Day2.part1
Partie 2: distance max = 35
AOC2026Day2.part2
vvvvvv
~

AOC2026Day2.part1
Partie 2: distance max = 32
AOC2026Day2.part2
rybryb
~
Partie 2: distance max = 33
AOC2026Day2.part2
vrvbvg
~

AOC2026Day2.part2
Partie 1: distance = 3960
AOC2026Day2.part1
Partie 2: distance max = 6445
AOC2026Day2.part2
gorbbogrvgvbgbroobvrrbrvgobboborobbgrbbgrooobovbbgobrbrobrrbrboooorvrrborogvgrbobbovgboogorbbobbvobvrbgvroogvrogbgrvggrbvrovrbgbovorbgovbvobvbrbgogrovbobobgobgovgvovvvgvvvrrrbbggbgvooovvbgroggoboobvvbgbboorobvbvobgbbbbvrbobgbvrrbbrrvvboobvrbgvbobovobgovvgbvgvovbggvvovrggbrrborggrbrrorvogbrobrggoorogvgbrvbobogggoborrggrgbvobbogobgvovbvvvobvorvgobrbogorovbgvvbbobbgrrogrogbrrggoorovbbboobvvoorvggbbogovbbovgbrovgobvgrrrovgogggbobbooovvbbbrgogobggoovgrbbvgvbogrggogbrvogvbgbbrvvvvbboorboorrbbgorbgorrorrvgoobbbvbooooggvborgbgggbgorogbvbgogvvbobvbbbbogogvvovgvrbggbggrovooooobvbbgboobobvbvgrogovbbvbvrbgovoorbogorbrobggrggooovbbbrogbvgoboorgvbrogoogrgrgoovorororbvorvvrggbbvbrgvboovovrborggrbvbbgboooogvbborrrbvvrvrrrogvborobvrboorrrgbogooogorbrbbgrvgvbbvrvbbgovggrogbvbbbgvgroogoovbbbvvoorvvorroobobvoogbrorrobovgobbgbovbroovvggvroggovbbbvvbbovogogbgoogrgbvbrrogvvororvrbgoovbrrgobvoobvgoogrvborbgbbgrorbgvoorgoboobgvvvvgvbbbovobroorvgbbbbovgbvbvgrgbvbovbrbgbbrvvrgrgooooorbbobgorvgoogvgrrovvrbobrbbvrgbrvrvrvgboobvrrbgbvggggoovbbbbrovvbgbroboboborggbrgbgobrogboorrrbbvgvboorr
~

OM4Tool.DecObj AOC2026Day2.m4c

OM4L.LinkEF System AOC2026Day2~
OM4X.LoadEF AOC2026Day2.efb OM4L.CompareEF AOC2026Day2.efb
