MODULE TestPQStress;

  IMPORT Out, PQ := PriorityQueue;

  CONST MaxSize* = 128;

  TYPE
    Item = RECORD
      priority: INTEGER;
      value: INTEGER
    END;

    Queue* = RECORD(PQ.Queue)
      items: ARRAY MaxSize OF Item
    END;

  VAR
    q: Queue;
    ids: ARRAY 201 OF INTEGER;
    seed: INTEGER;

  PROCEDURE Swap(a, b: INTEGER);
    VAR tmp: Item;
  BEGIN
    tmp := q.items[a]; q.items[a] := q.items[b]; q.items[b] := tmp;
    ids[q.items[a].value] := a; ids[q.items[b].value] := b
  END Swap;

  PROCEDURE GetPriority(i: INTEGER): INTEGER;
    RETURN q.items[i].priority
  END GetPriority;

  PROCEDURE Copy(a, b: INTEGER);
  BEGIN
    q.items[b] := q.items[a];
    ids[q.items[b].value] := b
  END Copy;

  PROCEDURE Enqueue(priority, value: INTEGER);
  BEGIN
    ASSERT(q.count < MaxSize);
    ASSERT(ids[value] = -1);
    q.items[q.count].priority := priority; q.items[q.count].value := value;
    ids[value] := q.count; PQ.Enqueue(q)
  END Enqueue;

  PROCEDURE Remove(value: INTEGER);
    VAR x: INTEGER;
  BEGIN
    x := ids[value];
    ASSERT(x # -1);
    ids[value] := -1;
    PQ.Remove(q, x)
  END Remove;

  PROCEDURE Dequeue;
  BEGIN
    ASSERT(q.count > 0);
    ids[q.items[0].value] := -1;
    PQ.Dequeue(q)
  END Dequeue;

  PROCEDURE UpdatePriority(priority, value: INTEGER);
    VAR x: INTEGER;
  BEGIN
    x := ids[value];
    ASSERT(x # -1);
    q.items[x].priority := priority;
    PQ.UpdatePriority(q, x)
  END UpdatePriority;

  PROCEDURE Check;
    VAR i, active: INTEGER;
  BEGIN
    active := 0;
    FOR i := 0 TO LEN(ids) - 1 DO
      IF ids[i] # -1 THEN
        ASSERT((ids[i] >= 0) & (ids[i] < q.count) & (i = q.items[ids[i]].value));
        INC(active)
      END
    END;
    ASSERT(active = q.count);
    FOR i := 1 TO q.count - 1 DO
      ASSERT(q.items[(i - 1) DIV 2].priority <= q.items[i].priority)
    END
  END Check;

  PROCEDURE Reset;
    VAR i: INTEGER;
  BEGIN
    FOR i := 0 TO LEN(ids) - 1 DO ids[i] := -1 END;
    PQ.Init(q); q.Swap := Swap; q.GetPriority := GetPriority; q.Copy := Copy
  END Reset;

  (* Park-Miller PRNG using Schrage's method to avoid 32-bit signed overflow. *)
  PROCEDURE NextInt(max: INTEGER): INTEGER;
  BEGIN
    seed := 16807 * (seed MOD 127773) - 2836 * (seed DIV 127773);
    IF seed <= 0 THEN INC(seed, 2147483647) END;
    RETURN seed MOD max
  END NextInt;

  PROCEDURE StressTest;
    VAR wave, step, op, val, prio, idx, lastPrio: INTEGER;
  BEGIN
    seed := 1234567;
    Reset;
    FOR wave := 1 TO 5 DO
      (* Fill & churn phase: bias toward Enqueue so the heap reaches MaxSize *)
      FOR step := 1 TO 400 DO
        op := NextInt(10);
        IF (op < 5) & (q.count < MaxSize) THEN
          val := NextInt(LEN(ids));
          WHILE ids[val] # -1 DO val := (val + 1) MOD LEN(ids) END;
          prio := NextInt(50); (* small range forces frequent duplicate priorities *)
          Enqueue(prio, val)
        ELSIF (op < 8) & (q.count > 0) THEN
          idx := NextInt(q.count);
          val := q.items[idx].value;
          prio := NextInt(50);
          UpdatePriority(prio, val)
        ELSIF (op = 8) & (q.count > 0) THEN
          idx := NextInt(q.count);
          val := q.items[idx].value;
          Remove(val)
        ELSIF q.count > 0 THEN
          Dequeue
        END;
        Check
      END;

      (* Drain phase: verify items emerge in non-decreasing priority order *)
      lastPrio := -1;
      WHILE q.count > 0 DO
        ASSERT(q.items[0].priority >= lastPrio);
        lastPrio := q.items[0].priority;
        Dequeue;
        Check
      END
    END;
    Out.String("StressTest passed (2000 randomized operations)."); Out.Ln
  END StressTest;

  PROCEDURE run*;
  BEGIN
    Reset;
    Enqueue(30, 100);
    Enqueue(10, 200);
    Enqueue(20, 1);
    Enqueue(20, 2);
    Enqueue(20, 3);
    Enqueue(20, 4);
    UpdatePriority(15, 2);
    Remove(3);

    WHILE q.count > 0 DO
      Check;
      Out.String("Priority: "); Out.Int(q.items[0].priority, 0);
      Out.String(" -> Value: "); Out.Int(q.items[0].value, 0);
      Out.Ln;
      Dequeue
    END;
    Check;

    StressTest
  END run;

END TestPQStress.

Oberon.Batch
  OM4P.Compile PriorityQueue.Mod/s TestPQStress.Mod/s~
  System.Free TestPQStress PriorityQueue~
~

TestPQStress.run
Priority: 10 -> Value: 200
Priority: 15 -> Value: 2
Priority: 20 -> Value: 4
Priority: 20 -> Value: 1
Priority: 30 -> Value: 100
StressTest passed (2000 randomized operations).
