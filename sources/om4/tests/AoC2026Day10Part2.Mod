MODULE AoC2026Day10Part2;

IMPORT Files, Texts, Oberon, U := AOCUtils, Log := SystemLog;

CONST
  MaxRows   = 125;
  MaxCols   = 125;
  MaxV      = 2048;          (* Max walkable tiles per region *)
  SetWords  = (MaxV + 31) DIV 32;
  MaxRobots = 16;
  MaxDepth  = 256;
  Inf       = 30000;

TYPE
  BitMask = ARRAY SetWords OF SET;
  State   = ARRAY MaxRobots OF HALFWORD;

VAR
  W: Texts.Writer;
  grid: ARRAY MaxRows, MaxCols OF CHAR;
  rows, cols: INTEGER;

  cellId: ARRAY MaxRows, MaxCols OF INTEGER;
  coordR, coordC: ARRAY MaxV OF BYTE;
  nxt: ARRAY 4, MaxV OF INTEGER;   (* 0:U, 1:D, 2:L, 3:R *)
  dist: ARRAY MaxV OF INTEGER;
  shelters: BitMask;

  vCount, numRobots: INTEGER;
  path: ARRAY MaxDepth OF State;

(* --- State comparison and canonical sorting --- *)

PROCEDURE StatesEqual(VAR a, b: State): BOOLEAN;
VAR i: INTEGER;
BEGIN i := numRobots - 1;
  WHILE (i >= 0) & (a[i] = b[i]) DO DEC(i) END
  RETURN i < 0
END StatesEqual;

PROCEDURE SortState(VAR s: State);
VAR i, j: INTEGER; key: HALFWORD;
BEGIN
  FOR i := 1 TO numRobots - 1 DO key := s[i]; j := i - 1;
    WHILE (j >= 0) & (s[j] > key) DO s[j + 1] := s[j]; DEC(j) END;
    s[j + 1] := key
  END
END SortState;

(* --- Build 1D transition graph & multi-source BFS heuristic --- *)

PROCEDURE BuildGraph;
VAR
  r, c, idx, d, nr, nc, u, w, head, tail: INTEGER;
  dr, dc: ARRAY 4 OF INTEGER;
  q: ARRAY MaxV OF HALFWORD;
BEGIN
  dr[0] := -1; dc[0] :=  0;  (* U *)
  dr[1] :=  1; dc[1] :=  0;  (* D *)
  dr[2] :=  0; dc[2] := -1;  (* L *)
  dr[3] :=  0; dc[3] :=  1;  (* R *)

  vCount := 0;
  numRobots := 0;
  CLEAR(shelters);

  FOR r := 0 TO rows - 1 DO
    FOR c := 0 TO cols - 1 DO
      IF grid[r, c] # "#" THEN cellId[r, c] := vCount; coordR[vCount] := r; coordC[vCount] := c;
        IF grid[r, c] = "@" THEN path[0][numRobots] := vCount; INC(numRobots)
        ELSIF grid[r, c] = "S" THEN U.Incl(shelters, vCount)
        END;
        INC(vCount)
      ELSE cellId[r, c] := -1
      END
    END
  END;

  SortState(path[0]);

  FOR idx := 0 TO vCount - 1 DO r := coordR[idx]; c := coordC[idx];
    FOR d := 0 TO 3 DO nr := r + dr[d]; nc := c + dc[d];
      IF (nr >= 0) & (nr < rows) & (nc >= 0) & (nc < cols) & (cellId[nr, nc] # -1) THEN
        nxt[d, idx] := cellId[nr, nc]
      ELSE nxt[d, idx] := idx
      END
    END
  END;

  (* Multi-source BFS backward from all shelters *)
  head := 0; tail := 0;
  FOR idx := 0 TO vCount - 1 DO
    IF U.In(idx, shelters) THEN dist[idx] := 0; q[tail] := idx; INC(tail)
    ELSE dist[idx] := -1
    END
  END;

  WHILE head < tail DO u := q[head]; INC(head);
    FOR d := 0 TO 3 DO  w := nxt[d, u];
      IF dist[w] = -1 THEN dist[w] := dist[u] + 1; q[tail] := w; INC(tail)
      END
    END
  END
END BuildGraph;

(* --- IDA* Search --- *)

PROCEDURE Heuristic(VAR s: State): INTEGER;
VAR i, h: INTEGER;
BEGIN h := 0;
  FOR i := 0 TO numRobots - 1 DO
    IF dist[s[i]] > h THEN h := dist[s[i]] END
  END
  RETURN h
END Heuristic;

PROCEDURE IsGoal(VAR s: State): BOOLEAN;
VAR i: INTEGER;
BEGIN i := numRobots - 1;
  WHILE (i >= 0) & U.In(s[i], shelters) DO DEC(i) END
  RETURN i < 0
END IsGoal;

PROCEDURE Step(VAR cur: State; d: INTEGER; VAR out: State): BOOLEAN;
VAR i, p, np: INTEGER;
  occ: BitMask;
  moved: BOOLEAN;
BEGIN
  CLEAR(occ);
  FOR i := 0 TO numRobots - 1 DO out[i] := cur[i]; U.Incl(occ, cur[i]) END;

  moved := FALSE;
  IF (d = 0) OR (d = 2) THEN
    FOR i := 0 TO numRobots - 1 DO p := out[i]; np := nxt[d, p];
      IF (np # p) & ~U.In(np, occ) THEN U.Excl(occ, p); U.Incl(occ, np);
        out[i] := np; moved := TRUE
      END
    END
  ELSE
    FOR i := numRobots - 1 TO 0 BY -1 DO p := out[i]; np := nxt[d, p];
      IF (np # p) & ~U.In(np, occ) THEN U.Excl(occ, p); U.Incl(occ, np);
        out[i] := np; moved := TRUE
      END
    END
  END;

  IF moved THEN SortState(out) END
  RETURN moved
END Step;

PROCEDURE OnPath(VAR s: State; depth: INTEGER): BOOLEAN;
VAR i: INTEGER;
BEGIN i := depth;
  WHILE (i >= 0) & ~StatesEqual(s, path[i]) DO DEC(i) END
  RETURN i >= 0
END OnPath;

PROCEDURE DFS(g, bound: INTEGER): INTEGER;
VAR f, d, res, minExcess: INTEGER;
  ns: State;
BEGIN f := g + Heuristic(path[g]);
  IF f > bound THEN minExcess := f
  ELSIF IsGoal(path[g]) THEN minExcess := -1
  ELSE minExcess := Inf; d := 0;
    WHILE (d < 4) & (minExcess # -1) DO
      IF Step(path[g], d, ns) & ~OnPath(ns, g) THEN path[g + 1] := ns; res := DFS(g + 1, bound);
        IF res = -1 THEN minExcess := -1
        ELSIF res < minExcess THEN minExcess := res
        END
      END;
      INC(d)
    END
  END
  RETURN minExcess
END DFS;

PROCEDURE SolveRegion(): INTEGER;
VAR bound, res: INTEGER;
BEGIN BuildGraph; bound := Heuristic(path[0]);
  REPEAT res := DFS(0, bound); LED(res);
    IF res # -1 THEN bound := res END
  UNTIL (res = -1) OR (res = Inf);
  IF res = -1 THEN res := bound END;
  Log.DebugInt("res", res, 1)
  RETURN res
END SolveRegion;

(* --- Read one blank-line-delimited region from Files.Rider --- *)

PROCEDURE ReadRegion(VAR R: Files.Rider): BOOLEAN;
VAR
  ch: CHAR;
  c: INTEGER;
  doneRegion: BOOLEAN;
BEGIN
  rows := 0;
  cols := 0;
  c := 0;
  doneRegion := FALSE;

  Files.Read(R, ch);
  WHILE ~R.eof & ~doneRegion DO
    IF ch = 0DX THEN
      (* Ignore CR *)
    ELSIF ch = 0AX THEN
      IF c = 0 THEN
        IF rows > 0 THEN doneRegion := TRUE END
      ELSE
        IF cols = 0 THEN cols := c END;
        INC(rows);
        c := 0
      END
    ELSE
      grid[rows, c] := ch;
      INC(c)
    END;
    IF ~doneRegion THEN Files.Read(R, ch) END
  END;

  IF c > 0 THEN
    IF cols = 0 THEN cols := c END;
    INC(rows)
  END
  RETURN rows > 0
END ReadRegion;

  PROCEDURE parse(VAR p: LONGINT);
    VAR i: INTEGER; S!: Texts.Scanner; ch: CHAR;
  BEGIN Texts.OpenScanner(S, Oberon.Par.text, Oberon.Par.pos);
    p := 1;
    REPEAT Texts.Read(S, ch) UNTIL ch = Texts.CR; Texts.Read(S, ch);
    rows := 0; cols := 0; i := 0;
    WHILE (ch = Texts.CR) OR (ch = "#") OR (ch = "@") OR (ch =".") OR (ch = "S") DO
      IF ch = Texts.CR THEN
        IF i = 0 THEN p := p*SolveRegion(); rows := 0; cols := 0
        ELSE IF i > cols THEN cols := i END; i := 0; INC(rows)
        END
      ELSE grid[rows, i] := ch; INC(i)
      END;
      Texts.Read(S, ch)
    END;
  END parse;

  PROCEDURE Solve*;
    VAR p: LONGINT;
  BEGIN parse(p);
    Texts.WriteString(W, "Partie 2: product = "); Texts.WriteInt(W, p, 1);
    Texts.WriteLn(W);
    Texts.Append(Oberon.Log, W.buf)
  END Solve;

BEGIN Texts.OpenWriter(W)
END AoC2026Day10Part2.

Oberon.Batch
  OM4P.Compile AoC2026Day10Part2.Mod/s~
  System.Free AoC2026Day10Part2~
~

Partie 2: product = 11424
AoC2026Day10Part2.Solve
###################
#@#...#@....#@....#
#.#.#.#.###.#.#####
#...#.#.#.#.#.#...#
#.#####.#.#.#.#.#.#
#....S#...#S#...#S#
###################

#########################
#@..#.#@....#@..#.#@....#
#.###.#.#####.#.#.#####.#
#.....#.#...#.#.#.#.#...#
#####.#.#.###.###.#.#.###
#....S#....S#....S#....S#
#########################

#########################
#@..#...#@....#.#@......#
#.#.#.#.#.#####.#.#.#####
#.#...#.#.#.....#.#.....#
#.#######.#.###.#.#####.#
#...#...#.#...#.#.#...#.#
#.#.#.###.###.#.#.###.#.#
#.#....S#.....#S#...#..S#
#########################

~

AoC2026Day10Part2.Solve
#################################
#@..#...#@..#...#@..#...#@..#...#
#.#.###.###.#.#.#.###.###.#.#.#.#
#.#...#.#...#.#.#.#.....#.#...#.#
#.#####.#.#####.#.#####.#.#####.#
#.......#.......#.......#.#...#.#
#.#############.#######.###.#.#.#
#......S#......S#......S#...#..S#
#################################

#########################################################################
#@..#.#@....#@....#@....#@....#@....#@..#.#@....#@..#.#@....#@#...#@....#
#.#.#.#.#.#.#####.#####.#.###.#.#####.###.#.###.#.#.#.#.#.###.###.#####.#
#.#.#.#.#.#.#...#.#.#...#...#.#.#...#.#...#.#.#.#.#.#.#.#.#.#...#.#...#.#
#.###.###.#.###.#.#.#.###.#.###.###.#.#.###.#.#.###.#.#.#.#.###.#.#.#.#.#
#....S#...#S#....S#....S#.#..S#....S#....S#...#S#....S#.#..S#....S#.#..S#
#########################################################################

#########################################
#@....#.#@#.....#@#...#.#@......#@..#...#
#.###.#.#.#.#.###.#.#.#.#.#####.###.#.#.#
#.#.#.#.#...#...#.#.#.#.#.....#.#.#...#.#
#.#.#.#.#######.#.#.#.#.#####.#.#.#####.#
#.#.#.#.#.......#.#.#.#.#...#.#.#...#...#
###.#.#.#.#######.#.#.#.#.#####.#.###.###
#......S#......S#...#..S#......S#......S#
#########################################

#################################################
#@..............#@....#.........#@#.......#.....#
#.#######.#####.#.###.#.#######.#.#.###.###.###.#
#.....#.#...#...#...#.#...#.....#.....#.#...#...#
#####.#.###.#.###.#.#######.#####.#####.#.###.###
#...#.#...#.#.#.#.#.......#...#.#.#.....#.#...#.#
###.#.###.#.#.#.#.#####.#.###.#.###.###.###.###.#
#...#...#.#.#...#.#...#.#...#...#...#...#...#...#
#.#####.#.#.###.#.###.#.###.###.#.#####.#.#####.#
#.....#...#...#.#.#...#...#...#.#.#...#.#.......#
###.#####.###.###.#.#.###.#.###.#.#.#.#########.#
#...#.......#...#...#.#.#.#.#...#.#.#.........#.#
#.###.#########.#####.#.#.###.###.#.#####.#####.#
#...#...#.#.....#.#...#.#...#...#.#...#.#.....#.#
#.#.###.#.#.###.#.#.###.###.###.#.###.#.#####.#.#
#.#.......#.#..S#.........#....S#...........#..S#
#################################################

#################################################################################################
#@........#.......#.#...........#...#.....#.....#@..#...#...#.............#.#...........#.......#
#.###.#####.#.###.#.#.#######.###.#.#.#.###.#.###.#.#.#.###.#.#.###.#####.#.#.#########.#.#####.#
#...#.#.....#...#...#.......#.#...#.#.#.....#...#.#...#...#...#.#...#.#.....#.....#...#.#...#.#.#
#.#.###.#######.#.#########.#.#.###.#.#########.#.#.#####.#.###.#.###.#######.###.#.#.#.###.#.#.#
#.#.....#...#...#.#.........#.#.#.#...#...#...#.#.#.#...#.#.#...#...#.......#...#.#.#.#.#.....#.#
#.#######.###.###.#.#########.#.#.#####.#.#.#.#.#.###.#.#.###.#####.#######.#.###.#.#.#.#####.#.#
#.#.......#...#...#.#.......#...#.......#.#.#...#.....#.#.....#...#.#...#...#.#...#.#.#.....#.#.#
#.###.#####.###.###.#######.#####.#########.#####.#####.#########.#.###.#.###.#.###.#.#####.###.#
#.....#.....#.....#.......#.......#.......#.#...#.#...#.#.....#...#.#...#...#.#...#.#.....#.....#
###.###.#####.###########.#.#.#####.#####.#.#.#.#.#.#.#.#.###.#.###.#.#####.###.#.#.#####.#####.#
#...#...#...#.#.....#.....#.#.#.....#...#.#...#.#...#.#.#.#.#.#.....#.....#...#.#.#.#...#.#.....#
#.###.#####.#.#.###.#.#####.###.#####.#.#.###.#.#####.#.#.#.#.###.#######.###.###.#.#.#.###.#####
#.#...#...#...#.#...#...#...#...#...#.#.#...#.#.#...#.#...#.#...#.#.........#.....#.#.#.....#...#
#.#.###.#.#.###.#.#.###.#.#.#.#####.#.#.###.#.#.#.###.#####.###.#.#.###############.#.#######.#.#
#.#.....#.#...#.#.#.#...#.#.#.....#...#...#.#.#.#.#...#.......#.#.#.#...............#.......#.#.#
#.#######.#####.#.###.#####.#####.#####.#.#.###.#.#.###.#####.#.#.#.#.#######.###.#########.#.#.#
#.#.....#.#.....#.....#.......#...#.....#.#...#.#...#...#.....#.#...#...#...#.#...#.......#.#.#.#
#.###.###.#.###########.#.#####.###.#########.#.#.#####.#.#####.###.###.#.#.#.#####.###.###.###.#
#.....#...#...#.........#.#.....#...#.......#.#.#...#...#...#...#...#...#.#.#...#.....#.#...#...#
###.###.#####.#########.#.#.#####.###.#####.#.#.###.#.#######.###.###.#####.###.#.#####.#.###.#.#
#...#...#...#.#.........#.#...#...#...#...#.#.#.#.#...#.......#.....#.#.....#.#.#.#.#...#...#.#.#
#.###.###.#.#.#.#############.#.###.###.###.#.#.#.###.#.#############.#.###.#.#.#.#.#.#####.#.#.#
#...#.#...#.#...#.......#...#.#...#...#.#...#...#...#.#.....#.......#.#.#.....#...#.#.#...#...#.#
###.#.#.###.###.#.#####.#.#.#.###.#.###.#.#.###.#.#.#.#####.#.#####.#.#.#####.#####.#.#.#.#####.#
#...#.#.#...#.#.#.....#...#.#...#...#...#.#.....#.#...#...#.#.#...#...#.....#.......#...#.#.....#
#####.#.#.#.#.#.#####.#####.###.#####.###.#######.#######.#.#.###.#####.###.#######.#####.#.#####
#.....#.#.#...#.#...#...#.#...#.....#.#...#.....#...#.....#...#.......#.#...#...#...#.....#.....#
#.###.#.#.#####.#.#####.#.###.###.#.#.#.###.###.###.#.#.#######.#####.###.#.#.#.#.###.###.#####.#
#...#.#.#.....#...#.....#...#...#.#.#.#.#...#.#.#.#.#.#.......#.#...#.....#.#.#.#.#...#.#.....#.#
#.#.###.#####.###.#.#####.#.###.###.#.#.#.###.#.#.#.#######.#.#.#.#.#####.###.#.#.#.###.###.###.#
#.#.....#...#.#...#.#.....#.....#...#.#...#.#...#...#.......#.#...#.#.....#...#.#.#...#.#...#...#
#.#######.#.#.#.###.###########.#.#.#.#####.#.###.###.#######.#####.#.#####.###.#####.#.#.###.###
#.......#.#...#.#.#.......#...#...#.#.#...#.#...#...#...#...#.#...#.#...#.#.#.#.....#.#.....#.#.#
#######.#.###.#.#.#######.#.#.#####.#.#.#.#.###.###.#.#.#.###.#.#.#.###.#.#.#.#####.#.#######.#.#
#.....#.#.#...#.#.......#...#...#...#...#.#.....#.#.#.#.#.#...#.#.#...#.#.#.#.....#.#.#.......#.#
#.#####.#.#####.#.###.#########.#########.#.#####.#.###.#.#.###.#.###.#.#.#.#.#.###.#.#.#######.#
#...#...#.....#.#...#.....#...#.......#...#.#...#.#.....#.#.....#.....#...#.#.#...#...#.....#...#
#.#.#.#######.#.#.#####.#.#.#########.#.###.#.#.#.#######.###############.#.#.###.###.#####.#.###
#.#...#...#...#.#.#.....#.#.#.......#.#.#.....#.#.......#.................#.#...#.....#.....#...#
#.#####.###.###.#.#.#####.#.#.###.###.#.#########.#####.#.#################.###.#######.#####.#.#
#.#.......#.....#.#.....#.#.....#...#.#.........#.#.#...#.#...#...#.........#.....#...#...#...#.#
#.#####.#.#######.#####.#.#########.#.#########.#.#.#.###.#.#.#.#.#.#.###########.###.###.#####.#
#.#...#.#...#.......#...#.....#.....#.....#...#.#.#...#...#.#.#.#.#.#.#...#.....#.......#.#.....#
#.#.#.#.#.###.#####.#.#######.#.###.###.#.#.###.#.#####.###.#.###.#.###.#.#.###.#########.#.#####
#...#.#.#.....#...#.#.....#.#.#.#...#.#.#...#...#.#...#.#...#.#...#.#...#.#.#.#...........#.....#
#####.#########.#.#######.#.#.#.#.###.#.#####.###.#.#.#.#.###.#.#.#.#.###.#.#.#################.#
#...............#.........#.....#.....#........S#...#.....#.....#.#.....#......................S#
#################################################################################################

~

OM4Tool.DecObj AoC2026Day10Part2.m4c

OM4L.LinkEF System AoC2026Day10Part2~
OM4X.LoadEF AoC2026Day10Part2.efb OM4L.CompareEF AoC2026Day10Part2.efb
