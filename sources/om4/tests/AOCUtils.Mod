MODULE AOCUtils;
  IMPORT Kernel, Texts;

  CONST LONG_MAX* = LSL(1L, 63) - 1; BYTE_MAX* = LSL(1, 8);
    NORTH* = 0; EAST* = 1; SOUTH* = 2; WEST* = 3;

  TYPE Vector* = RECORD x*, y*: INTEGER END;
    Vec3* = RECORD x*, y*, z*: INTEGER END;
    List* = POINTER TO ListDesc;
    ListDesc* = RECORD n*: LONGINT; next*: List END;

  VAR DIRECTION4*: ARRAY 4 OF Vector; heaplimit*: INTEGER;

  PROCEDURE checkHeapLimit*;
  BEGIN ASSERT(Kernel.allocated <= heaplimit)
  END  checkHeapLimit;

  PROCEDURE ilog10*(x: LONGINT): INTEGER;
  (** Calculer le logarithme en base 10 d'un entier *)
    VAR r: INTEGER;
  BEGIN
    IF x <= 0 THEN  r := -1
    ELSE
      r := 0;
      WHILE x >= 10 DO INC(r); x := x DIV 10 END
    END

    RETURN r
  END ilog10;

  PROCEDURE strlen*(s: ARRAY OF CHAR): INTEGER;
    VAR r: INTEGER;
  BEGIN r := 0; WHILE (s[r] # 0X) & (r < LEN(s)) DO INC(r) END

    RETURN r
  END strlen;

  PROCEDURE strncmp*(a, b: ARRAY OF CHAR; l: INTEGER): INTEGER;
    VAR r, i: INTEGER;
  BEGIN i := 0; ASSERT(l > 0);
    WHILE  (i < l) & (i < LEN(a)) & (i < LEN(b)) & (a[i] # 0X) & (a[i] = b[i]) DO INC(i) END;
    IF i = l THEN r := ORD(a[i-1]) - ORD(b[i-1])
    ELSIF (i < LEN(a)) & (i < LEN(b)) THEN r := ORD(a[i]) - ORD(b[i])
    ELSE r := LEN(a) - LEN(b) END

    RETURN r
  END strncmp;

  PROCEDURE CopyString*(VAR d: ARRAY OF CHAR; s: ARRAY OF CHAR; offset: INTEGER);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (offset + i  <  LEN(s)) & (i < LEN(d)) & (s[offset + i] # 0X) DO d[i] := s[offset + i]; INC(i) END;
    IF i < LEN(d) THEN d[i] := 0X END
  END CopyString;

  PROCEDURE manhattan*(p1, p2: Vector): INTEGER;
  (*Calculer la distance de manhattan entre deux points*)
    RETURN ABS(p1.x - p2.x) + ABS(p1.y - p2.y)
  END manhattan;

  PROCEDURE manhattan3*(p1, p2: Vec3): INTEGER;
  (*Calculer la distance de manhattan entre deux points*)
    RETURN ABS(p1.x - p2.x) + ABS(p1.y - p2.y) + ABS(p1.z - p2.z)
  END manhattan3;

  PROCEDURE printVector*(VAR W: Texts.Writer; p: Vector);
  BEGIN Texts.Write(W, "("); Texts.WriteInt(W, p.x, 1); Texts.Write(W, ","); Texts.WriteInt(W, p.y, 1);Texts.Write(W, ")")
  END printVector;

  PROCEDURE min*(a, b: INTEGER): INTEGER;
    VAR r: INTEGER;
  BEGIN IF a < b THEN r := a ELSE r := b END

    RETURN r
  END min;

  PROCEDURE max*(a, b: INTEGER): INTEGER;
    VAR r: INTEGER;
  BEGIN IF a > b THEN r := a ELSE r := b END

    RETURN r
  END max;

  PROCEDURE abs*(a: INTEGER): INTEGER;
    VAR r: INTEGER;
  BEGIN IF a > 0 THEN r := a ELSE r := -a END

    RETURN r
  END abs;

  PROCEDURE pgcd*(a, b: INTEGER): INTEGER;
    VAR r: INTEGER;
  BEGIN
    WHILE b # 0 DO r := a MOD b; a := b; b := r END
    RETURN a
  END pgcd;

  PROCEDURE ppcm*(a, b: INTEGER): INTEGER;
  BEGIN
    RETURN a DIV pgcd(a, b)*b
  END ppcm;

  PROCEDURE toIntOfs*(c: ARRAY OF CHAR; i: INTEGER): INTEGER;
    VAR r: INTEGER; ch: CHAR;
  BEGIN r := 0;
    WHILE (i < LEN(c)) & (c[i] # 0X) DO ch := c[i];
      IF (ch >= "0") & (ch <= "9") THEN r := r*10; INC(r, ORD(ch) - ORD("0")) END;
      INC(i)
    END

    RETURN r
  END toIntOfs;

  PROCEDURE toInt*(c: ARRAY OF CHAR): INTEGER;
    RETURN  toIntOfs(c, 0)
  END toInt;

  PROCEDURE baseToString*(x: LONGINT; base: INTEGER; VAR s: ARRAY OF CHAR);
    VAR i, j, l: INTEGER; c: CHAR;
  BEGIN ASSERT(x >= 0);
    l := 0;
    REPEAT s[l] := CHR(ORD("0") + x MOD base); x := x DIV base; INC(l) UNTIL x = 0; s[l] := 0X;
    i := 0; j := l - 1; WHILE i < j DO c := s[i]; s[i] := s[j]; s[j] := c; INC(i); DEC(j) END; (*reverse digits*)
  END baseToString;

  PROCEDURE toString*(x: LONGINT; VAR s: ARRAY OF CHAR);
  BEGIN baseToString(x, 10, s)
  END toString;

  PROCEDURE AppendIntToString*(VAR s: ARRAY OF CHAR; n: INTEGER);
    VAR l, l0, i, j: INTEGER; c: CHAR;
  BEGIN l0 := 0; WHILE s[l0] # 0X DO INC(l0) END;
    l := l0; REPEAT s[l] := CHR(ORD("0") + n MOD 10); n := n DIV 10; INC(l) UNTIL n = 0; s[l] := 0X;
    i := l0; j := l - 1; WHILE i < j DO c := s[i]; s[i] := s[j]; s[j] := c; INC(i); DEC(j) END; (*reverse digits*)
  END AppendIntToString;

  PROCEDURE dist32*(a, b: Vec3): LONGINT;
    VAR dx, dy, dz: LONGINT;
  BEGIN dx := a.x - b.x; dy := a.y - b.y; dz := a.z - b.z;

    RETURN dx*dx + dy*dy + dz*dz
  END dist32;

  PROCEDURE sort*(VAR h: List);
    VAR max: LONGINT; r!, p!, q!, t!: List;
  BEGIN r := h; t := NIL;
    WHILE r # NIL DO max := r.n; p := NIL; q := r;
      WHILE q.next # NIL DO
        IF q.next.n > max THEN max := q.next.n; p := q END;
        q := q.next
      END;
      IF p # NIL THEN q := p.next; p.next := q.next ELSE q := r; r := r.next END; (*remove q from original list*)
      q.next := NIL;
      IF t = NIL THEN h := q; t := h ELSE t.next := q; t := q END (*append q to the destination list*)
    END
  END sort;

    PROCEDURE sortInt*(VAR A: ARRAY OF INTEGER);
      VAR L, R, x: INTEGER;

      PROCEDURE sift(VAR A: ARRAY OF INTEGER; L, R: INTEGER);
        VAR i, j, x: INTEGER;
      BEGIN j := L; x := A[j];
        REPEAT i := j; j := 2*j + 1;
          IF (j+1 < R) & (A[j] > A[j+1]) THEN INC(j) END ;
          IF (j < R) & (x >= A[j]) THEN A[i] := A[j] END
        UNTIL (j >= R) OR (x < A[j]);
        A[i] := x
      END sift;

    BEGIN L := LEN(A) DIV 2; R := LEN(A); (*heapsort*)
      WHILE L > 0 DO DEC(L); sift(A, L, R) END ;
      WHILE R > 0 DO
        DEC(R); x := A[0]; A[0] := A[R]; A[R] := x; sift(A, L, R)
      END
  END sortInt;

  PROCEDURE rotQ*(w, h, x, y: INTEGER; VAR rx, ry: INTEGER);
  BEGIN ASSERT((x >= 0) & (x < w)); ASSERT((y >= 0) & (y < h));
    ry := x; rx := h - y - 1;
  END rotQ;

(*map operations*)
  PROCEDURE Incl*(VAR m: ARRAY OF SET; e: INTEGER);
  BEGIN INCL(m[e DIV 32], e MOD 32)
  END Incl;

  PROCEDURE Excl*(VAR m: ARRAY OF SET; e: INTEGER);
  BEGIN EXCL(m[e DIV 32], e MOD 32)
  END Excl;

  PROCEDURE In*(e: INTEGER; m: ARRAY OF SET): BOOLEAN;
    RETURN e MOD 32 IN m[e DIV 32]
  END In;

  PROCEDURE Card*(m: ARRAY OF SET): INTEGER;
    VAR c, i: INTEGER;
  BEGIN c := 0;
    FOR i := 0 TO LEN(m)*32 - 1 DO IF i IN m[i DIV 32] THEN INC(c) END END;
    RETURN c
  END Card;

  PROCEDURE QNext(size, idx: INTEGER): INTEGER;
    RETURN (idx + 1) MOD size
  END QNext;

  PROCEDURE QSend*(VAR Q: ARRAY OF LONGINT; VAR head: INTEGER; tail: INTEGER; val: LONGINT): BOOLEAN;
    VAR status: BOOLEAN; n: INTEGER;
  BEGIN status := FALSE; n := QNext(LEN(Q), head);
    IF n # tail THEN status := TRUE; Q[head] := val; head := n END
    RETURN status
  END QSend;

  PROCEDURE QReceive*(VAR Q: ARRAY OF LONGINT; head: INTEGER; VAR tail: INTEGER; VAR val: LONGINT): BOOLEAN;
    VAR status: BOOLEAN;
  BEGIN status := FALSE;
    IF tail # head THEN status := TRUE; val := Q[tail]; tail := QNext(LEN(Q), tail) END
    RETURN status
  END QReceive;

BEGIN DIRECTION4[NORTH].x := 0; DIRECTION4[NORTH].y := -1;
  DIRECTION4[EAST].x := 1; DIRECTION4[EAST].y := 0;
  DIRECTION4[SOUTH].x := 0; DIRECTION4[SOUTH].y := 1;
  DIRECTION4[WEST].x := -1; DIRECTION4[WEST].y := 0;
  heaplimit := (Kernel.heapLim - Kernel.heapOrg)*3 DIV 4
END AOCUtils.

Oberon.Batch
  OM4P.Compile AOCUtils.Mod/s~
  System.Free AOCUtils~
~

OM4Tool.DecSym AOCUtils.sm4
