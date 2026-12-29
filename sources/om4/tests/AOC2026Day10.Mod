MODULE AOC2026Day10;
  IMPORT SYSTEM, Display, Fonts, Texts, Oberon, U := AOCUtils, Log := SystemLog, UT := UTHash2, PQ := PriorityQueue;

  CONST size = 125;

  TYPE Grid = ARRAY size, size OF CHAR; Distance = ARRAY size, size OF HALFWORD;
    Node = POINTER TO NodeDesc;
    NodeDesc = RECORD(UT.ItemDesc) pos: ARRAY 24 OF BYTE; idx: INTEGER; g, h: HALFWORD END;

    Queue = RECORD(PQ.Queue) items: ARRAY 40000 OF INTEGER END; (*INTEGER type instead of node to prevent OM4G trap 1*)

    VECx12 = ARRAY 6 OF INTEGER;

  VAR W: Texts.Writer;
    nodes: UT.Hash; q: Queue;

  PROCEDURE ShowTagR(n: UT.ItemDesc);
    VAR tag: INTEGER;
  BEGIN SYSTEM.GET(SYSTEM.ADR(tag) - 4, tag); Log.DebugHex("tag ItemDesc", tag)
  END ShowTagR;

  PROCEDURE ShowTagP(i: UT.Item);
    VAR tag: INTEGER;
  BEGIN SYSTEM.GET(ORD(i) - 8, tag); Log.DebugHex("tag UT.Item", tag)
  END ShowTagP;

  PROCEDURE getHashVECx12(p: VECx12): INTEGER;
    RETURN UT.HashIntArray(p)
  END getHashVECx12;

  PROCEDURE getHash(k: UT.ItemDesc): INTEGER;
  BEGIN (*ShowTagR(k);*)
    RETURN getHashVECx12(k(NodeDesc).pos)
  END getHash;

  PROCEDURE equal(a, b: VECx12): BOOLEAN;
    VAR i: INTEGER;
  BEGIN i := LEN(a) - 1;
    WHILE (i >= 0) & (a[i] = b[i]) DO DEC(i) END
    RETURN i < 0
  END equal;

  PROCEDURE isEqual(a, b: UT.ItemDesc): BOOLEAN;
    RETURN equal(a(NodeDesc).pos, b(NodeDesc).pos)
  END isEqual;

  PROCEDURE newNode(): UT.Item;
    VAR n!: Node;
  BEGIN NEW(n);
    RETURN n
  END newNode;

  PROCEDURE clearNode(n: UT.Item);
  BEGIN CLEAR(n(Node)^)
  END clearNode;

  PROCEDURE Enqueue(n: Node);
    VAR t!: UT.Item;
  BEGIN t := UT.Find(nodes, n^);
    IF t = NIL THEN UT.Add(nodes, n) ELSE ASSERT(t(Node).idx = -1) END;
    n.idx := q.count;
    q.items[q.count] := ORD(n);
    PQ.Enqueue(q)
  END Enqueue;

  PROCEDURE Dequeue;
    VAR n!: Node; t!: UT.Hash;
  BEGIN ASSERT(q.count > 0); n := SYSTEM.VAL(Node, q.items[0]); n.idx := -1;
    PQ.Dequeue(q)
  END Dequeue;

  PROCEDURE Reset;
    VAR n!: Node; t!: UT.Item;
  BEGIN n := nodes.head(Node);
    WHILE n # NIL DO t := UT.Next(n); UT.Delete(nodes, n);
      n := t(Node)
    END;
    PQ.Init(q);
    ASSERT(nodes.head = NIL)
  END Reset;

  PROCEDURE Swap(a, b: INTEGER);
    VAR tmp: INTEGER; na!, nb!: Node;
  BEGIN
    tmp := q.items[a]; q.items[a] := q.items[b]; q.items[b] := tmp;
    na := SYSTEM.VAL(Node, q.items[a]); nb := SYSTEM.VAL(Node, q.items[b]);
    na.idx := a; nb.idx := b
  END Swap;

  PROCEDURE GetPriorityP1(i: INTEGER): INTEGER;
    RETURN 0
  END GetPriorityP1;

  PROCEDURE Copy(a, b: INTEGER);
    VAR nb!: Node;
  BEGIN q.items[b] := q.items[a];
    nb := SYSTEM.VAL(Node, q.items[b]); nb.idx := b
  END Copy;

  PROCEDURE Init1;
  BEGIN PQ.Init(q); q.Swap := Swap; q.GetPriority := GetPriorityP1; q.Copy := Copy
  END Init1;

  PROCEDURE Search1(g: Grid; h, w: INTEGER; VAR d: Distance): INTEGER;
    VAR i, j, si, sj, ci, cj, dir: INTEGER; c!, n!: Node; k!: NodeDesc; t!: UT.Item;
      r: INTEGER;
  BEGIN Init1; r := 0; CLEAR(k);
    FOR i := 0 TO h-1 DO
      FOR j := 0 TO w-1 DO d[i, j] := 0FFFEH
      END
    END;
    FOR si := 0 TO h-1 DO
      FOR sj := 0 TO w-1 DO
        IF g[si, sj] = "S" THEN t := UT.NewItem(nodes); c := t(Node); (*ShowTagP(c);*)
          c.pos[0] := si; c.pos[1] := sj; d[si, sj] := 0;
          Enqueue(c); (*shelter*)
          WHILE q.count > 0 DO c := SYSTEM.VAL(Node, q.items[0]); Dequeue;
            ci := c.pos[0]; cj := c.pos[1];
(*            Log.DebugInt("ci", ci, 1); Log.DebugInt("cj", cj, 1);*)
            FOR dir := 0 TO 3 DO i := ci + U.DIRECTION4[dir].x; j := cj + U.DIRECTION4[dir].y;
(*              Log.DebugInt("i", i, 1); Log.DebugInt("j", j, 1);*)
              IF ((g[i, j] = ".") OR (g[i, j] = "@")) & (d[ci, cj] + 1 < d[i, j]) THEN
                (*this path to neighbour is better than any previous one. Record it!*)
                d[i, j] := d[ci, cj] + 1;
                k.pos[0] := i; k.pos[1] := j;
                t := UT.Find(nodes, k);
                IF t = NIL THEN t := UT.NewItem(nodes); n := t(Node); n.pos := k.pos; n.idx := -1; UT.Add(nodes, n)
                ELSE n := t(Node)
                END;
(*                Log.DebugHex("n", ORD(n));*)
                IF n.idx = -1 THEN (*add n to priority list*) Enqueue(n) END
              END
            END
          END;
          Reset
        END
      END
    END;
    FOR i := 0 TO h-1 DO
      FOR j := 0 TO w-1 DO
        IF g[i, j] = "@" THEN INC(r, d[i, j]) END
      END
    END;
(*    Log.DebugInt("r", r, 1)*)
    RETURN r
  END Search1;

  PROCEDURE GetPriorityP2(i: INTEGER): INTEGER;
    VAR n!: Node;
  BEGIN n := SYSTEM.VAL(Node, q.items[i])
    RETURN 0 + n.g + n.h
  END GetPriorityP2;


  PROCEDURE Init2;
  BEGIN PQ.Init(q); q.Swap := Swap; q.GetPriority := GetPriorityP2; q.Copy := Copy
  END Init2;

  PROCEDURE UpdatePriority(n: Node);
  BEGIN PQ.UpdatePriority(q, n.idx)
  END UpdatePriority;

  PROCEDURE print(g: Grid; d: Distance; n: Node; nb: INTEGER);
    VAR i: INTEGER;
  BEGIN
    FOR i := 0 TO nb-1 DO Texts.Write(W, "("); Texts.WriteInt(W, n.pos[2*i], 1);
      Texts.Write(W, ","); Texts.WriteInt(W, n.pos[2*i+1], 1);
      Texts.WriteString(W, ") "); Texts.WriteString(W, ", ");
    END;
    FOR i := 0 TO nb-1 DO Texts.Write(W, g[n.pos[2*i], n.pos[2*i+1]]) END;
    Texts.WriteString(W, " / "); Texts.WriteInt(W, n.g, 5); Texts.WriteInt(W, n.h, 5);
    Texts.WriteLn(W); Texts.Append(Oberon.Log, W.buf)
  END print;

  PROCEDURE Search2(g: Grid; h, w: INTEGER; d: Distance): INTEGER;
    VAR i, j, nx, ny, n, hs, th: INTEGER; c!, nn!: Node; k!: NodeDesc; t!: UT.Item; col: BYTE;
  BEGIN Init2; n := 0; CLEAR(k); col := W.col; t := UT.NewItem(nodes); c := t(Node);
    FOR i := 0 TO h-1 DO
      FOR j := 0 TO w-1 DO
        IF g[i, j] = "@" THEN c.pos[2*n] := i; c.pos[2*n+1] := j; INC(n) END (*new robot found*)
      END
    END;
    c.g := 0; Enqueue(c); (*start node*)
    WHILE q.count > 0 DO LED(q.count); c := SYSTEM.VAL(Node, q.items[0]); Dequeue;
      U.checkHeapLimit;
(*      print(g, d, c, n);*)
      i := 0; WHILE (i < n) & (g[c.pos[2*i], c.pos[2*i+1]] = "S") DO INC(i) END;
      IF i = n THEN (*solution found*) Reset
      ELSE
        FOR j := 0 TO 3 DO
          k.pos := c.pos; hs := 0;
          (*compute neighbour coordinates and h score*)
          FOR i := 0 TO n-1 DO nx := k.pos[2*i] + U.DIRECTION4[j].x; ny := k.pos[2*i+1] + U.DIRECTION4[j].y;
(*Log.DebugInt("nx", nx, 1); Log.DebugInt("ny", ny, 1);*)
            IF (g[nx, ny] = ".") OR (g[nx, ny] = "S") OR (g[nx, ny] = "@") THEN
              (*move j is valid for robot i*)
              k.pos[2*i] := nx; k.pos[2*i+1] := ny
            END;
            th := d[k.pos[2*i], k.pos[2*i+1]]; IF hs < th THEN hs := th END
          END;
          t := UT.Find(nodes, k);
(*Log.DebugHex("t", ORD(t));*)
          IF t = NIL THEN t := UT.NewItem(nodes); nn := t(Node);
            nn.pos := k.pos; nn.h := hs; nn.g := 0FFFEH; nn.idx := -1; UT.Add(nodes, nn); W.col := Display.yellow
          ELSE nn := t(Node); W.col := Display.green
          END;
          IF c.g + 1 < nn.g THEN (*this path to neighbour is better than any previous one. Record it!*)
            nn.g := c.g + 1;
(*            Texts.WriteString(W, "  "); print(g, d, nn, n);*)
            IF nn.idx = -1 THEN (*add n to priority list*) Enqueue(nn)
            ELSE UpdatePriority(nn) END
          END;
          W.col := col
        END
      END
    END;
    ASSERT(i = n);
(*    Log.DebugInt("c.g", c.g, 1)*)
    RETURN 0 + c.g
  END Search2;

  PROCEDURE parse(VAR p1, p2: LONGINT);
    VAR S!: Texts.Scanner; ch: CHAR; height, width, i: INTEGER; grid: Grid;
      d: Distance;
  BEGIN Texts.OpenScanner(S, Oberon.Par.text, Oberon.Par.pos);
    Log.DebugInt("Node size", SYSTEM.SIZE(NodeDesc), 1);
    p1 := 1; p2 := 1;
    REPEAT Texts.Read(S, ch) UNTIL ch = Texts.CR; Texts.Read(S, ch);
    height:= 0; width := 0; i := 0;
    WHILE (ch = Texts.CR) OR (ch = "#") OR (ch = "@") OR (ch =".") OR (ch = "S") DO
      IF ch = Texts.CR THEN
        IF i = 0 THEN (*p := p*process(grid, height, width);*) p1 := p1*Search1(grid, height, width, d);
          p2 := p2*Search2(grid, height, width, d);
          height := 0; width := 0
        ELSE IF i > width THEN width := i END; i := 0; INC(height)
        END
      ELSE grid[height, i] := ch; INC(i)
      END;
      Texts.Read(S, ch)
    END;
    UT.Reset(nodes); Oberon.Collect(0)
  END parse;

  PROCEDURE parts*;
    VAR p1, p2: LONGINT;
  BEGIN parse(p1, p2);
    Texts.WriteString(W, "Partie 1: product = "); Texts.WriteInt(W, p1, 1);
    Texts.WriteLn(W);
    Texts.WriteString(W, "Partie 2: product = "); Texts.WriteInt(W, p2, 1);
    Texts.WriteLn(W);
    Texts.Append(Oberon.Log, W.buf)
  END parts;


BEGIN Texts.OpenWriter(W);
  UT.Init(nodes, getHash, isEqual, newNode, clearNode)
END AOC2026Day10.

Oberon.Batch
  OM4P.Compile AOC2026Day10.Mod/s~
  System.Free AOC2026Day10 UTHash2 PriorityQueue SystemLog Math AOCUtils~
~

Partie 1: product = 48384
Partie 2: product = 11424
AOC2026Day10.parts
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

Partie 1: product = 47145369600
AOC2026Day10.parts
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

OM4Tool.DecObj AOC2026Day10.m4c

OM4L.LinkEF System AOC2026Day10~
OM4X.LoadEF AOC2026Day10.efb OM4L.CompareEF AOC2026Day10.efb
