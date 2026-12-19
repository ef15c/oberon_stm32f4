MODULE AOC26Day09Part2;

  IMPORT Files, Texts, Oberon, Out;

  CONST
    MaxRows = 160;
    MaxCols = 160;
    MaxCells = MaxRows * MaxCols;
    MaxTrail = 200000;

    (* Indices des 6 pieces : 0:'|', 1:'-', 2:'F', 3:'7', 4:'L', 5:'J' *)
    AllPieces = {0..5};

  TYPE
    (* Journal d'annulation pour eviter la copie de grille sur la pile *)
    Journal = POINTER TO JournalDesc;
    JournalDesc = RECORD
      trailPos: ARRAY MaxTrail OF INTEGER;
      trailDom: ARRAY MaxTrail OF SET;
    END;

  VAR
    rows, cols, totalCells, openCount: INTEGER;
    dom: ARRAY MaxCells OF SET;
    dirMask: ARRAY 4 OF SET;     (* 0:Nord, 1:Sud, 2:Ouest, 3:Est *)
    oppDir: ARRAY 4 OF INTEGER;
    pieceVal: ARRAY 6 OF INTEGER;

    jnl: Journal; trailTop: INTEGER;

    (* Tableaux auxiliaires pour la propagation et la detection de sous-boucles *)
    dirty: ARRAY MaxCells OF BOOLEAN;
    visited: ARRAY MaxCells OF BOOLEAN;

    led: INTEGER;

  PROCEDURE InitTables;
  BEGIN
    (* Ports ouverts par direction *)
    dirMask[0] := {0, 4, 5}; (* Nord  : |, L, J *)
    dirMask[1] := {0, 2, 3}; (* Sud   : |, F, 7 *)
    dirMask[2] := {1, 3, 5}; (* Ouest : -, 7, J *)
    dirMask[3] := {1, 2, 4}; (* Est   : -, F, L *)

    oppDir[0] := 1; oppDir[1] := 0;
    oppDir[2] := 3; oppDir[3] := 2;

    pieceVal[0] := 2;  (* | *)
    pieceVal[1] := 3;  (* - *)
    pieceVal[2] := 5;  (* F *)
    pieceVal[3] := 7;  (* 7 *)
    pieceVal[4] := 11; (* L *)
    pieceVal[5] := 13; (* J *)
  END InitTables;

  PROCEDURE Card(s: SET): INTEGER;
    VAR i, n: INTEGER;
  BEGIN
    n := 0;
    FOR i := 0 TO 5 DO
      IF i IN s THEN INC(n) END
    END;
    RETURN n
  END Card;

  PROCEDURE FirstPiece(s: SET): INTEGER;
    VAR i, res: INTEGER;
  BEGIN
    res := -1;
    i := 0;
    WHILE (i <= 5) & (res = -1) DO
      IF i IN s THEN res := i END;
      INC(i)
    END;
    RETURN res
  END FirstPiece;

  PROCEDURE Neighbor(pos, dir: INTEGER): INTEGER;
    VAR r, c, res: INTEGER;
  BEGIN
    r := pos DIV cols;
    c := pos MOD cols;
    res := -1;
    IF (dir = 0) & (r > 0) THEN res := pos - cols
    ELSIF (dir = 1) & (r + 1 < rows) THEN res := pos + cols
    ELSIF (dir = 2) & (c > 0) THEN res := pos - 1
    ELSIF (dir = 3) & (c + 1 < cols) THEN res := pos + 1
    END;
    RETURN res
  END Neighbor;

  PROCEDURE SetDom(pos: INTEGER; newDom: SET): BOOLEAN;
    VAR d, nb: INTEGER; ok: BOOLEAN;
  BEGIN
    ok := TRUE;
    IF newDom = {} THEN
      ok := FALSE
    ELSIF newDom # dom[pos] THEN
      jnl.trailPos[trailTop] := pos;
      jnl.trailDom[trailTop] := dom[pos];
      INC(trailTop);
      dom[pos] := newDom;
      dirty[pos] := TRUE;
      FOR d := 0 TO 3 DO
        nb := Neighbor(pos, d);
        IF (nb >= 0) & (dom[nb] # {}) THEN dirty[nb] := TRUE END
      END
    END;
    RETURN ok
  END SetDom;

  PROCEDURE RestoreTrail(savedTop: INTEGER);
  BEGIN
    WHILE trailTop > savedTop DO
      DEC(trailTop);
      dom[jnl.trailPos[trailTop]] := jnl.trailDom[trailTop]
    END
  END RestoreTrail;

  (* Verifie les chaines deja  fixees et interdit la fermeture prematuree d'une boucle *)
  PROCEDURE PruneSubLoops(): BOOLEAN;
    VAR i, curr, prev, next, d, len, p: INTEGER;
      ok, stepFound: BOOLEAN;
  BEGIN
    ok := TRUE;
    FOR i := 0 TO totalCells - 1 DO visited[i] := FALSE END;

    i := 0;
    WHILE (i < totalCells) & ok DO
      IF (Card(dom[i]) = 1) & ~visited[i] THEN
        visited[i] := TRUE;
        len := 1;
        prev := -1;
        curr := i;
        stepFound := TRUE;
        WHILE stepFound & ok DO
          stepFound := FALSE;
          p := FirstPiece(dom[curr]);
          d := 0;
          WHILE (d <= 3) & ~stepFound & ok DO
            IF p IN dirMask[d] THEN
              next := Neighbor(curr, d);
              IF (next >= 0) & (next # prev) THEN
                IF next = i THEN
                  IF len < openCount THEN ok := FALSE END
                ELSIF Card(dom[next]) = 1 THEN
                  visited[next] := TRUE;
                  INC(len);
                  prev := curr;
                  curr := next;
                  stepFound := TRUE
                END
              END
            END;
            INC(d)
          END
        END;

        IF ok & (len < openCount) THEN
          prev := -1;
          d := 0;
          WHILE (d <= 3) & (prev = -1) DO
            p := FirstPiece(dom[i]);
            IF p IN dirMask[d] THEN
              next := Neighbor(i, d);
              IF (next >= 0) & (Card(dom[next]) = 1) THEN prev := next END
            END;
            INC(d)
          END;

          curr := i;
          stepFound := TRUE;
          WHILE stepFound & ok DO
            stepFound := FALSE;
            p := FirstPiece(dom[curr]);
            d := 0;
            WHILE (d <= 3) & ~stepFound & ok DO
              IF p IN dirMask[d] THEN
                next := Neighbor(curr, d);
                IF (next >= 0) & (next # prev) & (Card(dom[next]) = 1) THEN
                  visited[next] := TRUE;
                  INC(len);
                  prev := curr;
                  curr := next;
                  stepFound := TRUE
                END
              END;
              INC(d)
            END
          END;

          IF ok & (len + 1 < openCount) THEN
            p := FirstPiece(dom[curr]);
            FOR d := 0 TO 3 DO
              IF p IN dirMask[d] THEN
                next := Neighbor(curr, d);
                IF (next >= 0) & (Card(dom[next]) > 1) THEN
                  prev := Neighbor(next, oppDir[d]);
                  IF prev = curr THEN
                    IF (dom[next] * dirMask[oppDir[d]]) # {} THEN
                      stepFound := FALSE;
                      FOR i := 0 TO 3 DO
                        IF (i # oppDir[d]) & (Neighbor(next, i) >= 0) THEN
                          IF (Card(dom[Neighbor(next, i)]) = 1) &
                             (FirstPiece(dom[Neighbor(next, i)]) IN dirMask[oppDir[i]]) &
                             visited[Neighbor(next, i)] THEN
                            stepFound := TRUE
                          END
                        END
                      END;
                      IF stepFound THEN
                        ok := SetDom(next, dom[next] - dirMask[oppDir[d]])
                      END
                    END
                  END
                END
              END
            END
          END
        END
      END;
      INC(i)
    END;
    RETURN ok
  END PruneSubLoops;

  PROCEDURE Propagate(): BOOLEAN;
    VAR i, d, nb: INTEGER;
      newDom: SET;
      changed, ok: BOOLEAN;
  BEGIN
    FOR i := 0 TO totalCells - 1 DO
      dirty[i] := (dom[i] # {})
    END;

    ok := TRUE;
    changed := TRUE;
    WHILE changed & ok DO INC(led); LED(led);
      changed := FALSE;
      i := 0;
      WHILE (i < totalCells) & ok DO
        IF dirty[i] & (dom[i] # {}) THEN
          dirty[i] := FALSE;
          newDom := dom[i];
          FOR d := 0 TO 3 DO
            nb := Neighbor(i, d);
            IF (nb < 0) OR (dom[nb] = {}) THEN
              newDom := newDom - dirMask[d]
            ELSE
              IF (dom[nb] * dirMask[oppDir[d]]) = {} THEN
                newDom := newDom - dirMask[d]
              END;
              IF (*dom[nb] <= dirMask[oppDir[d]]*) dom[nb] - dirMask[oppDir[d]] = {} THEN
                newDom := newDom * dirMask[d]
              END
            END
          END;
          IF newDom # dom[i] THEN
            changed := TRUE;
            ok := SetDom(i, newDom)
          END
        END;
        INC(i)
      END;
      IF ok & ~changed THEN
        IF ~PruneSubLoops() THEN ok := FALSE
        ELSE
          i := 0;
          WHILE (i < totalCells) & ~changed DO
            IF dirty[i] THEN changed := TRUE END;
            INC(i)
          END
        END
      END
    END
    RETURN ok
  END Propagate;

  PROCEDURE Search(): BOOLEAN;
    VAR i, best, bestCard, c, p, savedTop: INTEGER;
      solved: BOOLEAN;
  BEGIN
    solved := FALSE;
    IF Propagate() THEN
      best := -1;
      bestCard := 99;
      FOR i := 0 TO totalCells - 1 DO
        c := Card(dom[i]);
        IF (c > 1) & (c < bestCard) THEN
          bestCard := c;
          best := i
        END
      END;

      IF best = -1 THEN
        solved := TRUE
      ELSE
        savedTop := trailTop;
        p := 0;
        WHILE (p <= 5) & ~solved DO
          IF p IN dom[best] THEN
            IF SetDom(best, {p}) THEN
              solved := Search()
            END;
            IF ~solved THEN RestoreTrail(savedTop) END
          END;
          INC(p)
        END
      END
    END
    RETURN solved
  END Search;

  PROCEDURE parse;
    VAR S!: Texts.Scanner; ch: CHAR; i: INTEGER;
    curCol: INTEGER;
  BEGIN Texts.OpenScanner(S, Oberon.Par.text, Oberon.Par.pos);
    rows := 0; cols := 0; curCol := 0;
    totalCells := 0; openCount := 0;
    REPEAT Texts.Read(S, ch) UNTIL ch = Texts.CR; Texts.Read(S, ch);
    WHILE (ch = ".") OR (ch = "#") OR (ch = Texts.CR) OR (ch = "F")
    OR (ch = "L") OR (ch = "7") OR (ch = "J") OR (ch = "-") OR (ch = "|") DO
      IF ch = Texts.CR THEN
        IF curCol > 0 THEN
          IF cols = 0 THEN cols := curCol END;
          INC(rows);
          curCol := 0
        END
      ELSE
        IF ch = "#" THEN dom[totalCells] := {}
        ELSE
          INC(openCount);
          IF ch = "." THEN dom[totalCells] := AllPieces
          ELSIF ch = "|" THEN dom[totalCells] := {0}
          ELSIF ch = "-" THEN dom[totalCells] := {1}
          ELSIF ch = "F" THEN dom[totalCells] := {2}
          ELSIF ch = "7" THEN dom[totalCells] := {3}
          ELSIF ch = "L" THEN dom[totalCells] := {4}
          ELSIF ch = "J" THEN dom[totalCells] := {5}
          END
        END;
        INC(totalCells);
        INC(curCol)
      END;
      Texts.Read(S, ch)
    END;
    IF curCol > 0 THEN INC(rows) END
  END parse;

PROCEDURE PrintScore;
VAR
  i, r, c, p: INTEGER;
  total, term: LONGINT;
BEGIN
  total := 0;
  FOR i := 0 TO totalCells - 1 DO
    IF dom[i] # {} THEN
      r := i DIV cols;
      c := i MOD cols;
      p := FirstPiece(dom[i]);
      term := pieceVal[p];
      INC(total, term * (1L + r + 1000 * c))
    END
  END;
  Out.Int(total, 0);
  Out.Ln
END PrintScore;

PROCEDURE Solve*;
BEGIN
  InitTables;
  trailTop := 0;
  parse;
  IF Search() THEN PrintScore
  ELSE Out.String("Aucune solution trouvee."); Out.Ln
  END
END Solve;

BEGIN NEW(jnl)
END AOC26Day09Part2.

Oberon.Batch
  OM4P.Compile AOC26Day09Part2.Mod/s~
  System.Free StackTrace AOC26Day09Part2~
~

662985
AOC26Day09Part2.Solve
F-7#F7
L.....
F..JF.
L..7..
F.....
L-J#LJ
~

2663193
AOC26Day09Part2.Solve
F7F-.....7
|||F..|L..
..||FJL-..
...LJF-..J
L..7#L..-7
F..JF-.F7|
|F7#L..|||
|||F...JLJ
||||..---7
LJLJL----J
~

8770222102
AOC26Day09Part2.Solve
F---7F7#F7F7F---7#F7F..7F--7F...7#F--7F7F7F-7F7F7F..-7F7F----7F----7F7F7F7#F7F7F7F7F-7F7F---7F7F7#F7F--7F--7#F7#F-7F-7F7F----..-7F7F7F7F-7F7
L-7FJ||FJ||LJF--JFJ|L...|F....J.JFJF-J|LJ|L7LJ||||..FJ||L--7FJL7F--J|||LJ|FJ||||||LJFJ||L--7LJLJ|FJ|L7FJ|F7L7|L7|FJL7||||F---..-J|LJLJLJFJ||
F7|L-JLJFJL-7L7F7L7|#F..........7L7|F7..-J#L-7||....L7||#F7|..-J|F7#||L-7|L..|LJ|L-7L7|L--7L--7FJL7|FJL7LJL7|L7LJL--JLJLJL----7F7|F-..--J#..
|LJF---7|#F7|FJ||FJL7L-7..FJF7|FJFJ|||..F7#F7||L..LJFJ|L7|||..-7LJ....#FJL-..JF-JF-JFJL--7L---JL7#|LJF7L7#FJ|#|F----..-7F-7F-7LJ..L-..--7F..
L--JF7FJL-JLJ|#||L-7L--J..JFJ||L7L7||||LJ|FJ||L7..F-J#L7||LJ|F7|F-.L7.7L7F...FJF7L-7L7F7#L7F---7L7L--JL7L7L7L7|L--7F..7LJ#LJ#L--..------JL7|
F-7FJ...7F7F7L7||F7|F--7L7#L7||FJFJ||LJF-JL7|L7|..JF7F7|||F7LJ||L-....L7LJ......L7FJFJ||F7LJF-7L7L-7F--JFJFJFJL7F..|..|F7F-7F--7..F-7F-7F7||
|FJL-.....LJL7LJ..|LJF7L7L7FJLJL7L7LJF-JF7FJL-J|..-J|||||LJ|F7LJF--J#L7L7#L7F-J.7||FJFJLJ|F7L7L7L-7|L-7FJ#L7L--JL..|..|||L7LJF-J..|FJ|FJ||||
||F7F-....---JF-..|F7||#|FJL-7F-JFJF-JF-J|L..7FJ|F--J|||L7#LJL-7|F7#F7L7|F7|L7F..LJ|FJF--J||#L7L7FJL--JL7F7|F-7F--J|LJLJL-JF7L-7LJ||FJ|#|LJ|
||||L--JL----7|#...|LJ|FJ|F--JL7#L7L-7L-7|F..JL7||F7#||L7L--7F-JLJL7|L-JLJ||FJ|..-7LJFJF7FJL7FJFJL----7FJ||||#LJF7FJF------JL--JF7||L7L-JF7|
||||F-7#F7F--JL7...|F-JL7|...--JF7L-7L-7||L---7LJ..L7||FJF--JL-7F--JL7F--7LJL7|L--JF-J#||L-7|L7L-7F7F-JL7||||F--J||FJ#F7F7#F7F7FJ||L-JF7FJLJ
||||L..FJ|L---7L.|||L7F7|L...7F7|L-7|F-J||F7F7..7..-J|||FJF7F7FJL7F7#||#FJF--JL---7L7F7||F7|L7|F-J||L7F7||LJLJF--J|L--JLJL7||||L7|L7F-JLJF7#
|LJ|#..|FJ#F7#L7..LJFJ||L-7..LJ|L7FJ||#FJ||LJ|..JL7#FJ|||FJ|||L7FJ|L7LJFJFJF7F7#F-JFJ||||..|FJ|L7FJL7LJ|||F---JF7FJF-7F7F-J|LJL7||FJL7F7FJL7
|F7...LJL-7||F7|..-7L7|L--JLJF-J#|L-JL7|FJL-7|L..-JFJFJ|LJFJ||FJ|#..J#FJFJ#||||FJF7|FJLJ|...L7L7|L7FJF7|LJ|F7#FJ|L7|#LJLJF7|F-...||F7LJLJF-J
LJ..|L--7FJ|||LJL7#|FJL-----7L--7L7F..J||F7FJL7...7|FJ#L7FJ#||L7L-..7FJFJF7|LJ|L7|LJL..7|...7L7||#|L-JLJF7..L7|FJ#|L7F7F7|||L-...|||L---7L-7
F-..L-7FJL-JLJF-7L-JL---7F7FJF--JFJL..FJ|||L-7||..||L7F7||F7||#|F-..|L7|FJ||F-J#|L7F7..J||L7|FJ|L7|F--7FJ|..-J|L--JFJ|LJLJLJF--J||||F--7L-7|
L-..-7|L--7F--JFJF----7FJ||L7L7#FJF--JL7LJ..-JLJ..||FJ|||LJ||L7LJF-J|FJLJFJ||#F7|FJ||.-7LJFJ|L7L7|LJF7LJFJL7F-JF---JFJF--7F7|#F-JLJLJF7L-7LJ
F7#F7||F7#||F-7L-JF7F-JL-J|#L7L-JFJF--7L--..---7..||L7|||F-J|FJF7L-7|L7F-JFJL7||||FJL.FJF7L7L7|FJL7FJL-7L7FJ|F..F-7#|FJF7LJ||FJF-----JL-..F7
..FJLJ||L7LJL7L7F-J|L----7|F7..-7L7|F..F-7..F--J..|..J||||#FJL7||F7||FJL-7L-7||||||F-....L7L7||L-7|L--7|FJL-JL..JFJFJL-JL-7LJ|FJF-..-7F-..J|
..L--7|L7L7F7|FJL-7L7F7F-JLJL..7|FJ||..L7|||L--7.....-JLJ|FJF-J|||LJ|L7F-JF-J||||||L7F7..#|FJ|L7#||#F7|LJF7F-----J#|F-----JF7|L7|F..-JL7..FJ
..#F7||FJFJ||||F7#L7|||L------7LJL-JLJ|FJ||L7F7||L7F-----JL7|F7|||F7L-JL7#L-7LJ||||FJ||||FJL-JFJFJL7|LJF-J|L-.....7|L7F-7F7..|FJ|..7#F-JLJL7
..7||||L7|#|||LJ|F7|LJL7F-7F-7L--7F---J|FJL7||..|FJL7F7#F7#|LJ|||LJL---7L7F7L-7||LJ|FJLJ||F--7|#L-7|L7FJF7....|...J|FJL7|||..||#|..JFJF-7F7|
L..|LJL7|L...L-7|||L--7||FJL7|F7FJL--7FJ|F7||L..LJF-J||FJL-JF-J||#F7#F7L7|||F7||L7FJL--7LJL7#LJF--J|#|L-JL......F7FJL-7|||LJLJL7|L7FJFJ#LJ||
F..JF-7LJF...F-J|||#F7||||F7|LJ|L7F--J|FJ|LJL-7L7FJF-J|L-7F...7|L-J|FJ..J|||||||FJL7F7#L7F7L--7L--7|FJF7F7..7L7..|L7F-J|LJF----J|FJ|FJ#F-7||
...FJ#L-7L..|L-7LJL7|LJ|||||L-7|FJ|F7#||#|F--7L-J..JF-JF7||....L7F7|L-..7LJ..||||F-J|L7#||L---JF7FJ|L7|LJ|..JFJ..L-J|F-JF-JF7F--JL-JL7FJFJ||
...|#F-7L7..|#FJF7FJL-7LJ|||F-J|L7||L-JL7LJF7|F-7..FJF7|LJLJ|.....||F--7L-7..LJ||L7#|FJFJL-7F-7||L7|#|L7#LJ#FJF..F-7LJF7L7FJLJF-----7LJFJFJ|
LJLJFJFJFJLJL7L-J|..-7|F7LJ|L7FJ#|||F---J#FJ|LJFJ|LJ#|||F---J|FJ..J|L-..F-JLJF7LJFJFJ|FJF--JL7||...|FJFJF--7L7L-JL7|F-JL-J|F--JF---7|F-J#L-J
F-7#L7L-JF7F7L---J..7LJ|L-7L-JL7FJLJL-7F7FJFJF7L7L7F-J|||F7F7|L7L-7L7F..L-7F-JL-..#L7|L7L-7#FJ|L...|L7|#|F-J#|F..-JLJF7F7FJL--7|F--J|L7F7#F7
L7|F7L---J||L7F--7L7L--JF7L7F-7|L-7F--J|LJFJFJL-JFJL-7||LJLJ|L7L7#L7....F-JL7F--....JL7|F7|FJFJ#F-JL-JL7||#F-JL..7F7FJLJLJF--7LJL--7|FJ|L7..
FJLJL7F7F7LJ#LJF7|FJF7F7||#||FJ|F7||#F7L-7L7L---7L--7||L7F--J#L7|F7...|LJF--J|F-.|..F-JLJ|||FJF7L-7F7F7LJL7L--7..J||L7F7F7L-7|F--7FJLJ#|FJ..
|F--7LJLJL-----JLJL-J..LJL7LJL7||||L7||F-JFJ#F7#L7F-J....|#F7#FJLJ....|F-JF7FJ|F...J|F7F-JLJL-J|F7LJ||L---J#F..|F7|L-J|LJL7FJ|L-7|L7F-7||#||
||F-JF---7F---------7..--7|#F7|||||FJ|LJF7L7FJL7#||F7..L..FJL7L7F-...LJL7FJLJFJ|..F-J||L---7F--J|L7FJL7F---7L..LJLJF7FJF-7LJFJF-J|FJL7LJL7||
|||F-J#F7||F--7#F---JL7#FJL7|..||||L7L7FJL-JL-7|FJ||||....|F-JFJL-7..7F-JL--7L7|LJL7#||F-7#||F7#L7LJF..|F--JF7|F-7FJ|L-JFJF7L-JF7LJF7|F..J||
LJ||F--JLJ|L-7L7|F---7L7L7FJ|..|||L7|FJL7#F7#FJ|L7|||L..7|||F7|F--J..J|#F7F7|FJL-7FJFJ|L7L7|LJL7#L-7L..||F7FJLJL7LJ#L-7FJFJL7F-JL7#|LJ|..-J|
F-J|L--7F7L7#L7|LJF7#L7L-JL-JLJLJL7||L7FJFJ|FJFJ#|||L7F-J||||||L7F7L-7L-J|||||F-7||#L7L7|FJ|F--JF-7|F7..||||F7F7L7F7F7LJ#|F..|F-7L7L-7LJF7FJ
|F7|F--J||FJF-JL7#|L..JF-7F-7F---7|||#||#L7|L7|F7|||FJL7FJ||||L7|||F7L7F-J||||L7|||F7L7|||#||F7#L7|||L..|||||LJL7LJLJL---JL..|L7L-JF-JF-JLJ#
LJLJL7F7||L7L--7L-JF...J#LJ#LJF--JLJ|FJL7FJ|FJ||LJ||L7FJL7|||L7|LJ||L7||F7|||L7|||LJ|FJ|||FJ||L7FJ|||F7|LJLJL-7#L7F-7F-7F-...JFJ#F7L7FJ#F7F7
F7#F7LJLJL-JF-7L7F-JF..--7F7F7L7F--7|L-7||FJL7||F-JL7LJF7LJ|L7|L7FJL7||||||||#|||L-7||#|||L7||FJ|FJ|||||F-----JF7LJFJL7LJF...7|F7||FJL--JLJ|
||FJL-7#F7F7|FJ#LJF7L---7LJ|..#LJF-JL--JLJL--JLJL7F.....L--JFJ|FJ|F-J||LJLJ|L7LJ|F7||L7LJ|FJ||L7||FJLJLJL------JL7#L-7L-7L...|LJLJ||F7F----J
||L--7L7|LJLJL7F--J..---JF7L..---JF7F---7F--7F---JL..L..7F-7L7||FJL-7|L7F--JFJF-J||||FJF..|FJL7|||L7F-7F7F------7L7#FJF-JF-J|L7F-7LJ||L7F7F7
|L-7#L7|L7F7F7LJF--...7F-JL-7F----JLJF--JL7FJL7F-7F7....J|FJFJ||L7F-J|FJL--7L7L7FJ||||#L...L-7|LJ|FJL..|LJF--..7L7L7L7L-7L-7L7|L7|F7|L7||LJ|
|F7L-7||#||LJL7FJF-.|..|#F7FJ|F---7F-JF7F7..F7LJ#||LJL-7FJ|FJ#LJFJL-7||F---JFJFJL7LJ|L7F-J.-7LJF7LJ#F..|F7|F-..J#L7L7L--JF7L-JL-JLJLJ#LJ|F7|
LJL-7||L7LJ#F7||#L-....|FJ|L-JL--7|L--JLJL..JL7#FJL---7||FJ|F7F-JF7FJ||L-7F7|#L..JF7|FJ|F7.7L7FJL7F7L7LJ|LJL-----7L-JF--7|L--7F-7F7F7F-7||LJ
F-7FJ|L7|F7FJ|LJF-7F...|L7L------JL-7F7F-7..-7|FJF-7F-J||L7||LJF...L7|L7#LJ|L-7..7||LJ#LJL..FJL-7LJ|FJF7|F7F-----J#F7|F-J|F--J..J|||||FJ|L-7
L..L7|FJLJLJFJF7L7|L7..L7|F7F7F--7F7LJLJ#||F7|||FJFJL7#|L7LJ|F7L...FJL-JF--JF-J.7..L-7#F-...|F7FJF7LJFJLJ|LJ#F-7F-7|LJL7FJL7#F..-JLJLJL7|F-J
F..-J|L--7F7L-JL-JL7|..-J|||..L7#LJL-7F-7|||||||L7L-7L7|FJF..|L7F.LJ#F--JF-7|#F....F7L7L-...J||L-JL-7|F7#L7F7|FJ|FJ|F-7LJF7L7|..----7F7LJL7#
L---7|F--J..F7F-7F7LJL7#FJ||..-JF-..7LJFJ|LJ|||L7L7FJFJ|L7L..JFJL...7L---JFJL-J.-..J|FJF-..F-J|#F7#FJ|||F-J|LJL7|L-JL7L7FJL7LJL----7||L7F7L7
F7F7|LJF7F..JLJFJ|L--7L-JFJ||F-7L-..L-..#L-7|||FJFJL7|#L7|#F--JF-7..JF--7#L7F--...7#LJ#L--.L-7|FJL-JFJ..L--JF-7LJF--...J|F7L-------JLJ#LJ|FJ
|LJLJF7|||..F--JFJF..JF7FJ#LJL7L-7#L7F..7F-J|||L7L7FJL-7|L7..7FJFJL7FJF7L7#|L--7L.L7#F7F-...-JLJF--7L7..7F--J#L--JF7...7LJL---------7#F7FJL7
L---..|||L..|F-7|#L..FJ||F----JF7L--J|..JL-7||L7L7|..7FJL-J..JL7|F-JL7|L7L-JF7FJF..JFJ|L-...F-7FJF-JFJL7LJF7###F7FJLJL7|F7F--7F7F7F7L-J|L7FJ
F-....J|L--JLJFJ|F7FJ|#||L7F7F7||F-7#|L7F7#LJL-J#||..|L7#F-JF-7|LJF7FJL7L--7|LJ#L7.-JFJ#F-7LJFJ|FJF-JF-JF7|L7#FJLJF-7FJ..LJF7LJLJLJL---JFJL7
|F..F7FJF--7F7L-J|LJFJFJL7||LJLJLJ#L-JFJ||F7F7F7FJ|..L7L7|F7|FJL--J||F7|F--JL7F-7L.F7|F7..JF7L7|L7|F..F-JLJFJFJF-7|#LJF..7#||F-7F7#F7F7#L-7|
LJFJ||L7L-7LJL--7|F7|#L7FJLJF7#F7F7F-7L-JLJLJLJ|L-J||FJFJLJ|||F7F-7|LJLJL-7F7LJFJ#.JLJ|L..-J|#LJ#LJL..J#F--JFJFJ#|L7F7|..L7|LJFJ|L7|LJL7F7LJ
#FJFJL7|F-JF7F-7LJ||L-7LJF7FJL-JLJLJFJF7F---7F7L--7||L7..7#|||..L7|L7#F7F7LJ|F7L--..7FJF..F7L7#F7F7F7#F7L---JFJF7L7LJLJLJFJ|F-JFJFJ|F--J..F7
FJFJF7LJL--J|L7L-7|L7FJF7||L---7F--7L-J|L--7|||F7FJLJFJ..|FJ||..7||FJFJ..|F-J..F7F..JL7L7||L7L-JLJLJL-J..-7F7L7||#L-7F7F7L-JL..JFJ#||F--..J|
|FJFJL7F7F7#L-JF7|L7||FJLJL----J|F7L-7#L-..J||LJLJF7#L7||||FJ|L7||LJ#L-..|L-7..J||..7#L-JLJ#L---7F---7F..7LJL7LJL--7||LJ|F7F...7|F7|||F-7F7|
|L7L-7LJLJ|F-7FJ||FJ||L---------J..F7L--7..#||F7F-JL-7||LJ|L7|FJLJ#F----JL--JL-7||..JF---7#F--7#LJ#F7LJF7L--7L-7F7FJ|L7FJ||L...LJ|LJLJL7LJLJ
L-JF7L---7|L7|L7||L7||#F--------...JL---JLJFJLJLJF7F-J|L-7L7||L7F-7..7F-7F--7F-JLJ..7|F-7L7L-..F7#FJL7FJL--7L-7||..#L-J|FJ|F7FJF7|F-7F7L---7
F7#||F--.....|#||L-J|L7L-7F7F-7F...-------7|F--7FJLJF7L--J#||L-JL7L..JL7LJ#FJL7F7#L-J|L7L7|#F..J..JF7LJF--7|F7||L..7F-7||FJ||L-JLJL7|||F---J
|L7||L--..7L...J|F-7L-JF7LJLJ#LJF7F...----JLJF-JL---JL--7#FJL--7FJF7F7FJF--JF7|||F-7#L..#||FJ..-..7..F7|F-JLJ|||F--J|FJLJL-JL------JLJ|..--7
L7LJL7F7..JF--...L7|F7#||F--7F7FJ|L...-..---7L..7F----7FJFJF7F7||FJLJ||#L-7FJ|LJLJFJF-..-J|L7..7..J..|LJL7#F7LJLJF-7||F-7F-----------7|..--J
#L--7LJLJF7|F--..-J|||FJ|L-7|||L7L-----..--7L7..|L---7||FJFJ||LJ||#F-J|F-..L7L7F-7L7L----7|#LJ....7|||F-7L-JL7#F7L7LJ||FJ|F--7F..7F-7||L-7F7
#F7FJF-7FJLJL-7F--7LJ|L7L--JLJL7|F--------7L-JLJ|F---JLJL7|FJ|#FJL7|F-JL-..FJ#||FJFJF7F--JL---JF..||LJL7|F--7|FJL..F-J|L-JL-7LJ..JL7LJL--J||
FJLJFJ#LJF----JL7FJF7L-JF-7F7F7LJ|F-------JF-7F7|L-7F-7F7||L7L7L7FJLJF----JL-7LJL7|FJ|L7F-7F7F7L..||#F-JLJF7LJ|F-..|#FJF7F-7|F7L---JF7F---J|
L..7|F-7#L...7F7||FJL--7|#LJLJL-7|L--7F---7|FJ|||F-JL7LJ||L7L7|FJ|F--JF7F-7F7L7F7LJL7|FJ|#LJLJ|F7|||FJF7F-JL7FJL--JL-JFJ|L7|||L7F7F7..L7F--J
F..||L7L--...J|||||#F--J|F...---JL7F-J|F--J|L7||LJF7FJF-JL-J#||L7||F-....FJ|L7|||F7FJLJFJF----J|||LJL7|LJF--J|F-------J#L7|LJ|FJ||||..7||F7#
|FJ||#|F--..-7|||||FJF7FJL...-7F7FJL--J..7#..J|L--JLJFJF---7FJL7|||L7....|FJ#LJ|LJLJF--JFJF-7F7||L-7FJ|F-JF7FJL-7F------7|L--JL7|LJ||FJ|LJL7
LJFJ|FJ|F-..-J|||||L7..|F-----J|LJF-7F7..|F..-JF-----JFJF7FJ|F7||||FJL.|||L7F7#L7F7FJ#F7L7|#LJ|||F-JL-J|F-JLJF--J|F-----J|F7F7FJL-7||L-JF-7|
F7L7||FJL-..7FJLJLJ#L..|L----7FJF7L7LJLJLJL7F--JF7F7F-JFJLJFJ|||||...7..|L7||L--J|..F-JL-J|F7#LJLJF7F7#LJF7F-JF--JL-----7LJ|||L-7#|LJF-..FJ|
|L..|LJF7F..J|F7F7F--7||F----J|FJL-JF7#F7#FJL7F7|LJ|..-JF7#L-JLJ||......J#LJL7F-7.....7F-7||L7F---JLJL---JLJF7|F-------7L-7LJL--JFJF7L-..L-J
L7..JF7|LJF7FJ||||L7FJLJL7F7F7|L-7F..|FJL-JF7LJ...7L..F7||F-7F7#||||..F-7F---J|FJ..-..J|#LJL7|L-----7F------JLJ|F7F7#F7L--JF-7F7FJFJL---JF7#
#LJ.-J||F-JLJ#||..FJL7F...|LJ||F-J|..J|F---JL........LJLJ||FJ|L7||||LJL7|L-7F7|L-J...F7|F---JL---7F7LJF7#F7F7F7LJLJL7|L-7F7L..|||FJF7F7F7|L7
F-...7|LJF-7F-JL..L-7|L.|.JF7LJL--JL--JL-----..LJ#...--7FJ|L7L7|LJ||F--JL7#|||L7#FJ|||LJL-------7LJL-7||FJ...|L7F7F7LJF-J|L...|||L-J||LJLJFJ
|F...JL7#L7|L---7L7FJL-...7|L7F--7#F7F-7F7F...L--7LJF-7|L7L7L7|L7#LJL-7F7L-J|L7|FJFJLJF-7F------JF7F7|||L-...L7||LJL7FJF7L7...JLJF--JL7F-7L7
|L7L-7FJF7|L7#F7|FJL-7F-..|L7|L-7|FJLJ#||LJ.JL---JF7L7|L7L7|FJL7L7F7F7LJL---J#LJL-J#F7L7|L7F-7F7FJLJ||||F--..-JLJ#F7LJ#|L7|||F---J#F-7|L7L-J
|FJF7||FJ|L7L-J..|#F7LJF..|FJL--J|L--7FJL...---7#FJL7||#L-J|L-7..J||..F-7F7#F7#F7#F7||FJL-J|FJ|LJF--J|||L--..F7F--JL--7L7||LJL----7L7||FJF7#
||FJLJLJFJ#L---..|FJ|F....|L----7L---JL7F.|.--7L7|F7LJL-7F7L7FJ..FJ|..L7||L..L-JL..LJ|L-7F7|L-JF-JF-7LJL---7LJLJF7F--7L-JLJF--7F-7L-JLJL-JL7
|LJF7F-7L7F7F---J|L7|L...JL---7#L--7#F7LJ...-7L7LJ||F7F-J|L-JL-..JFJ|L-J|L-..---7..F7L7#LJLJ#F7|F7|#L7F---7|F--7||L-..F-7F7L-7|L7L7F7F-..7FJ
L7FJ|L7L7LJLJF--7L-JL-7|F----7|F7F7L-JL..JF--JFJF7..|LJF-JF7F-7...J#L--7|#F7F7F-J|LJL7|F7F---JLJ|||F7LJF7FJLJF7LJL7F..J#|..F-JL-J#LJLJF..LJ#
#LJFJFJ#L7F-7L7#L----7|||F---JLJLJL----..-JF7#|FJL..|F-JF-JLJ#LJF.F7F--JL-JLJ|L--J#F7|LJ|L------J|||L7FJLJF7FJL--7||..F-J..JF7F7F7F--7L7L--7
#F7..JF--JL7L7|F-----J|LJ..7F---..-----..--JL7LJF-7LJL-7L7F----7..||L7F---..7|F7#F..|L-7|F------7LJL7LJF--JLJF---J|L..L-7L--JLJLJLJF-J#L7F7|
FJL..7|F7F-J#LJL-----7|F7..||F-...F----7F7F7FJF-JFJ#F7#|FJ|F---J..JL7LJF7#..JLJL7|..L-..LJF7F7F7L7F7L--J#F---J#F-7|F-JF7|F-----7F-7....7||||
L----JLJLJF7F7F-7#F--JLJLJLJ|L-..JL--7#LJLJLJFJF-J#FJ|FJL-J..7F7|F--JF7|L7.-7F--JLJL7F..F7|||LJL7LJ|#F7#FJ#F7F7|FJLJF7||LJF7F7#|L7L....JLJLJ
F7F7F7F7F-JLJ|L7L-JF7F7F7F--J#F7F7#F-JF------JFJ#F7|FJL7F--..||LJL7F7|LJFJ...|#F7F-7LJFJ|LJ||#F7|F7L-JL7L-7||..||F7#|LJ|F-JLJL7L7L-7LJ#F7F7#
|LJLJLJLJF7F7L7L---JLJLJLJ#F7FJLJL-JF-JF--7F7FJF7||||F-J|F-7LJ|F--J..|F7L7|L....|L7|F7L7L-7LJFJLJ|L-7F7L--J||..||||FJF7LJF-7F7L7|F7L---JLJL7
L-7F7F--7|LJL7|F--------7#FJ|L7F---7|F7|F7LJ|L7..||||L-7|L7L7FJ..7#..LJ..JL--7|..FJLJL7|F-J#FJF7FJ#FJ||F---JLJLJLJLJFJ|F7L7|||FJLJL--7F-7F-J
F7||||F-J|#F7||L--7F---7L7L7|#LJF-7LJ|LJ|L-7L-J..JLJL7FJ|FJFJL7..JFJL7F..7#F7||..|F---JLJ#F-JFJLJF7L7|LJ#F7F-7F7F7F7L7LJL-J||LJF7F7F7|L7|L-7
|LJ|LJL7FJFJLJL---J|F-7L7L-JL--7L7L-7L-7|F-JF--JF----JL7LJFJF7|L7FJF-J|..JFJ|||..||#F----...7|F7FJL-J|F--JLJ#LJ||LJ.....--7|L-7|||LJ|L-JL7FJ
|F-J#F7LJFJF7F7F-7FJL7|#L-7F7F7L7L-7L7FJ|L--JF-7L7#F7F7|F-J#|LJFJL7|F7||F7L7||L..JL7L--7F...J||LJF--7|L------7FJ.....F..F-JL-7LJLJF7L---7|L7
||F--JL-..FJLJLJ#LJF-JL--7||||L7L--JFJL-JF---J#|FJFJLJ|||F7FJF-J##|||||||L7||L-7F--JF7FJL7L--J|F7|F-J|F------JL7..||||FJL---7|F-7FJ..7F7||FJ
||L--7F-..L7F7F--7#L..--7|LJLJ#L-7F7L----J#F7F7LJ#|F7FJ|LJ||FJ#F7FJ||||||FJ||#FJ|F-7||L7FJ#F-7LJ||L-7|L---7F7F7|...|LJL7F---J|L7|L-..LJLJ|L7
||#F7LJ#FJFJ|LJF7L--..-7||F--7F-7LJL-------JLJ...7LJ|L7L7FJ||F7||L7|||||||#||FJFJL7LJ|FJ|F7L7L-7||F7||F---J||||L...JF7#|L---7L7||F-7L7F7#L7|
||FJL-..JFJ#...JL7F---7LJ|L7FJL7L---7F7F-7F---...JF-JFJFJ|FJ||||L7|||||LJ|FJ|L7L--JF-JL7|||#|F-JLJ||LJL----JLJL-----JL7L--7FJ#|||L7L7LJL-7LJ
||L---..-JF-...--J|F--JF7L7||F7L---..||L7|L-7F7..#L-7|FJFJL7||||FJ|||||F-J|FJFJF-7FJF--J|||FJ|F-7#..F7F---..7F---7F---JF-7||F7LJ|FJ#|F--...7
LJF-------JF-----7||F-7|L7LJLJL----..J|FJL--J||LJF-7||L7L--J|||||FJLJ||L-7||#|FJ#LJ#L--..|...J|FJF....L---..|L--7LJF--7|FJ|LJL-7|L-7|L-7...|
F..F-7F----JF----J|..FJ|#L7F-7F7F7F.F7LJF-7#FJ..7L7||L7|F---J||||L-7FJL7FJ||FJL7F7F7#F7......FJL7L7|..F--...L--7L--JF-J||#L----JL-7||F7|||||
L..J#LJF----JF7F-7|..JFJF-J|FJ|LJ...J|F7L7L7L-..JFJ||FJ|L7F--JLJL7#||F7||FJ||F-J|LJL7|||...FJL-7L7|..|L--...--7L7F7FJF7|L--------7|||..|LJ||
F7F7#F-JF-7F7|||#LJL--JFJF-JL7|F..---J|L-JFJ#F..7L7||L-JFJL--..--JFJLJ|||..J|L7FJF--J||||FJ|F7#|FJL..|F----7F-JFJ||L-JLJF7F-7F-7FJ|||..L7#..
|LJL7|F7|FJ|LJLJF-----7L-J#F7LJL...--7L7F-J#FJ..L-JLJF--JF7#F..--7|F--J||..7|FJL7L7F7|LJ|L7LJ|FJL-7FJLJF--7|L-7L-JL-7F-..LJ#|L7LJ#LJLJL7L7..
L-7FJLJLJL7|F7F7L--7F7L7F7FJL----..-7L7|L--7L-..--7F7L7F7||FJF--7|||#F7|||FJ|L-7|FJ||L-7|#|F-J|F--JL7F-J#FJ|F7..-7F7LJF..7F7|FJF7#F7F7FJFJLJ
F-JL-7F7F7||||||F-7LJL7..LJF-7F7F7F7L-J|F--JF-7F7#||L7LJLJ||FJF7|||L7|||||L-JF-J||FJ|F-JL-JL7FJ|F7F7LJF--J#LJL..7||L7#L..LJ|LJ#|L7||||L-JF7#
|F--7||LJ|LJ|LJ|L..F7#L..--J#LJ||LJL7F7|L--7L7||L7LJFJF---JLJFJ..LJFJ|||||F-7|F7||..JL--7F--JL7LJLJL-7L7F----7F7LJ|FJF-7|F-JF-7|FJ||||F--JL7
LJF7||L-7L7#L-7|F..||F7..F-----J|F--J|||F--JFJ||FJF7|FJF--7F........FJ||LJL.....||..7#F7||F7F7L-7F-7FJ#LJF7F7LJL7FJL-JFJLJF7L...L7|||||F---J
F-JLJL7FJFJF7#||L..||||LJL------JL---JLJ|F-7L7..|FJLJL-JF7||..J|F.|.JFJL7F..F...|||FJFJLJLJ||..7||#LJ#F7FJLJL---JL7F--JF7FJL7...FJ|||||L-7F7
L-..-7|L7L-JL7|L7..JLJ|F--..-7F---------JL7|FJ..|L--7F7FJLJ|........FJ#FJ|....|||||L7L7F---J|..|||F7F7||L------..7||#F7|LJF7LJLJL7|LJLJF...|
F-..7|L-JF-7FJL7|L---7|L--..7|L--7F7#F7#F7||L7|||#F..|LJ#F7||||F7|..|F7|FJ||..|..||FJ#||F7F7||||||||||||#F7F---..||L-JLJF-JL7F7F7LJF-......J
L--.LJF7FJFJL7FJL-7F7||#F7..JL-7FJ|L7|L7||||FJ||L7|..L7F7|||||LJ|||||||||FJ||||..||L7FJ||||||||||LJ||||L7|LJF7F-JLJF---7L-7#LJ|||F7L-....--7
F-..F-JLJ#L-7LJF-7LJLJL-JLJF--7LJFJFJ|FJ|||||FJ|FJ|LJ#LJ|||||L7FJ|||||||||FJ|||LJ|L7|L7||LJ|||||L7FJ||L7|L-7|LJF7F7L--7L-7L--7LJLJ|F..-----J
L-..|#F7#F--JF-J#..7F-7F7F7|F-JF-JFJFJ|FJ||||L7|L7|#F-7FJ|||L7|L7|||||||||L7|||F7|FJ|FJLJF7||LJL7||FJL7||F7LJF-J|||F--JF7L--7L7F7FJL.....7F7
#F7LJFJL-JF-7|F--..||FJ|..||L7FJF-JFJ#|L7|||L7LJ#|L-JFJ|FJ|L7|L7||||||LJLJ#||LJ|LJL7|L-7FJLJL-7FJ|LJF-J|||..7L7FJ||L---JL7F7L7LJ|L7F7....LJ|
FJL7FJF7F-JFJ|L-7FJ||L7L..LJ#LJ#L7FJF-JFJLJL7L7F-JF-7L7|L7L7|L7|||LJ||#F---JL7FJF7FJ|F7|L7F7F7|L7L7FJF7|||..|FJL7|L7F-7F7LJL7|F7|#||||LJ|F7|
|F7LJFJ||F-JFJF...FJ|#|F7L--7#F--JL7|F7L7F--JFJ|F7L7L-JL7|FJL7|||L7#||FJF-7F7||FJ||#||LJ#|||||L7L7||FJ|..|L.LJ#FJL7|L7LJ|F--JLJ|L7LJLJF7LJLJ
LJ|F7L7LJL7FJ#L...|FJFJ|L7F-JFJF-7FJLJL-J|F-7|#||L7L---7LJL7FJ|||FJFJ|L7L7LJ||LJFJL7||#F-J|||L7L7LJ|L7L..L-...7|F7|L7L-7LJF--7#L-JF--....--7
#FJ|L7|F..J|#F--...L7L7|#||F-JFJ#||F-7F--J|FJ|FJ|#L7F...F7FJL7LJ|L7L7|FJFJ#FJ|F-JF-J|L7L-7||L7L7|F-JFJ#FJF--..||||L7|F7L--JF7L----JF-....7FJ
FJFJ#LJL..7L7|F7.J.7L7||FJ|L-7|F-J|L7LJF-7|L7||FJF......J|L7FJF-JFJ#||L7L-7|FJ..7L7FJFJF-J||FJ#||L-7L-7L7L--7LJ..|FJ|||F7F7|L7F7F-7L-..-7LJ#
L-J##F7F7FJFJ||L...|FJLJ|FJF7LJL-7|#L7FJFJL7|||L7L..F7..-J#||#|F7|F..L7L7FJ||F..JFJL-J#L-7||L-7||F-JF7L7|F--JF-..J|#LJLJ|||L7|||L7|F-7F7|F-7
F-7#FJLJ|L7L7||F-JLJL7F7LJ#||F---JL-7LJ#|F7|LJ|FJF-J||L...7|L7||||L..FJFJL7LJL7F7L-..-7F-J||F-J|||F7|L7||L-7#|F--7L---7FJ|L-J||L7||L7|||LJFJ
L7L-JF-7L-JFJ||L7F7F7||L---JLJF-7F-7L7#FJ||L7#||#L-7||F7..||FJ||LJF-..#L7FJF--J||F7..-JL7FJLJF7LJ|...#||L-7L7LJF-JF---JL7L--7|L7LJL7|LJL-7L7
FJF7FJ#|F7FJFJ|#||||||L--7F7F7|FJL7L7|FJFJ|FJFJL7F7LJ||L.LJ||FJL-7L7.....|#|F-7||||L-7#FJL---JL-7|...7|L-7L7L7#|F7L---7FJF7FJL7L--7LJ#F7#L7|
L-JLJ#FJ...#L-JFJ|||LJ#F-J|LJ||L7FJFJ|L7|FJ|#L--J||F-J...-7||L7F-J#||#|..L7LJFJ|||L7FJFJF-7F7F7FJLJL7|L7FJFJFJFJ||F7F-JL-J|L-7L7F..F7FJL-7||
F-----JF...7F-7|FJ||F--JF7|F7||FJL7L7..J|L7L7F---JLJF-..7FJ||FJL7F-JL7LJL-J#FJFJLJ#|L7L7L7|..|LJ#F7FJL7|L7|FJ#L7|LJ|L--7F..F-JFJL..JLJF7FJ||
L--..7FJ#L7|L7LJ|#LJL7F-JLJ|LJ|L7FJFJ..7L7L-JL7F--7FJF..|L7LJL7FJL-7FJF-7#F7L7L-7F7|FJFJFJ|..L7F7|LJF-J|FJLJF--JL-7|F7FJL..L-7|F7F-7F7|||#||
F--..LJ#F7LJFJF7|F-7#LJ#F..JF7|#|L7L7|.....---J..-J|#L-JL-J#F7LJF7#|L7L7L-JL-JF7LJ||L7|FJ#||L7LJ|L-7L-7LJ#F7L-7F-7|..|L--7L--JLJLJ#||LJ|L7LJ
L-7FJ#F-J|#FJFJ||L7L7#F7|..7|LJFJFJFJ|L.....7F7..F7L--7#F7F7|..-JL-JFJ#..-7F7FJL7FJ|FJ|L-7|L7|F7L-7|F7L7F-J|F7|L7|L..|F-7L--7F..-7FJL-7L...7
F7LJF-JF7L-JFJFJ|#L7L-JLJL..|F-JFJ#L7L7..J#.J|LJ|||F-7L-JLJ|L..-7F-7L....FJ|||F-J|FJL7|F-JL-J||L7FJ|||FJL-7||LJFJL--J||#|F-7LJ..-J|F7FJF...|
|L--JF7||F7FJ#|FJF7L7F7F7F..JL7FJF7#|FJL....7..7..||FJF-7F7L--7FJ|FJF.|..L7|LJL7FJ|F-J||F---7LJ#|L7||LJF--JLJF...---7|L7LJ#|F..--7|||..JFJLJ
|F7F7||||||L..J|FJL-J|||||..F-JL7||FJL-7..L....|..J|L7|FJ..F-7|L-JL7|..LJFJL-7FJL7LJ#FJLJF-7L--7|FJLJF7L7F7F7|...7F7|L7L--7...F7FJLJ...7L--7
||...|LJLJL7..-JL-7F-JLJLJLJ..-7LJ|L7F7|....7|LJ|F7L...L7..J#||F---J|..7#L-7FJ|F7|#F7|F7FJFJF7FJ|L7F-JL7|||||||L7LJLJ#L--7L...JLJ##F.F7L7F7|
LJ.-.L-7#F7|..7#F7LJF--7F---..-JF-J#LJ||L...JL-7|||F.......-7LJL7F--JL.|F--JL7||LJFJLJ..L7L7||L7L7|L7F7LJ|LJLJL7L-----7#FJF7L.F7F....JL7LJLJ
F-...7FJFJLJ..JFJL--JF7|L--7F7F7L----7||F7..F7FJ|||L7..|F7F-JF7#LJ#F...|L-7F-J|L-7|F7F..7L7||L7L7|L7LJ|F7L7F7F7L7F7F7FJFJFJL7.J...JF7F7L7F7#
|F-JFJL7L-7FJF-JF7F-7||L--7LJLJ|F----JLJ|L...||FJ||FJ|||||L--J|F7F7L...JF-JL-7|F7||||L-7L-J|L7L7||FJF-J|L7LJLJL7|||..L7L7L7#L...F7FJ||L7LJL7
LJF-JF-J#FJL7|F7|||FJ|L7F7L-7#FJL-----7FJF...|||FJ|L7||LJ|F-7FJ|LJL-----JF7F7|||||LJL7FJF7#L7|FJ|||FJF7|FJF7F-..LJ|..FJFJFJF-.||||L7|L7|F7FJ
#FJF7|F7FJF7|||LJLJ|FJ#LJL-7L-JF7F7F7FJ|FJFJ|LJ|L7L7|LJ#FJL7|L7L..-7F--7FJ|||||..|F--JL-JL7#LJ|FJ||L7|||L..||F..7FJ|LJ#L7L7L7....L-JL-J|..L7
FJFJ|LJ|L7|LJLJF7#FJ|F-----JF-7..||||L7||#L7L-7L-J#LJF--JF-J|FJF..#LJF-JL7|||||..|L--7F7F7L--7LJFJ|FJ||L7..||L.......-7FJFJFJL-..--7#F7L..7|
L7L7L--JFJ|F---JL7L7||F7F7F7|#|..|LJ|FJLJF-JF-JF7F---JF7FJF-J|#|...--JF7FJLJ|||..|F--J|LJL---J#FJFJ|FJ|FJLJ|L---7FJ..-JL-JFJF7F..-7L-JL-..||
FJFJF---JFJL7F7F7L-J|LJ||||||FJ|||F7|L-7#L7FJF-JLJF---J||#L-7L7|...F7FJ||F--J|L..J..7FJ#F-----7|FJ#||FJL--7L7F-7|L7..-7#F-JFJ||..7|F7F7F7|||
....JF-7FJF-J..|L7F7|F-J|||||L7||LJ||F7|F-J|#L7F-7|F---J..-7L7|LJL..|L7LJL7F7L-7F-..JL--JF7F7FJ|L-7LJ|F7F-JFJ|#LJ#|..-JFJF7L7||..JLJ||||||||
....FJ#|L7L-....#LJLJL7FJ||||FJ||F-JLJLJ|F7L-7LJ#LJL-..7..FJFJL7F-..JFJF--J|L7FJL7..-7F7FJ|||L7|F-JF-J||L-7L7L-7#FJL..7L7||FJ||..-7#||LJLJLJ
||..JF-JFJF-....------J..J|LJL7||L----7FJ..F-J#F-----..|||L7L7FJL7F-7L7L7F7L7LJF7|L--J|LJ#LJL-JLJF-JF7|L--JFJF7|FJF7..L7||||#LJ|F7L7LJ#F---7
LJ..FJF7L7|F7||F7F-7F7F..FJF...|L7F7F7||F..L..7|F7F7F7|||L7L7|L7FJ|FJFJFJ..FJF-JLJF7F7L---------7L7FJ|L7F--JFJ|||FJ|||FJ|||L--7||L7L---JF7FJ
##LJL-JL-JLJLJLJLJ#LJLJ#LJ#L...J#LJLJLJLJ#L-..JLJLJLJLJLJ#L-JL-JL-JL-J#L-..J#L----JLJL----------J#LJ#L-JL---J#LJLJ#LJLJ#LJL---JLJ#L-----JLJ#
~

OM4L.LinkEF System AOC26Day09Part2~
OM4X.LoadEF AOC26Day09Part2.efb OM4L.CompareEF AOC26Day09Part2.efb
