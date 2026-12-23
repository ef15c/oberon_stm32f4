MODULE TestPQ;

  IMPORT Out, PQ := PriorityQueue, Log := SystemLog;

  CONST MaxSize* = 128;

  TYPE
    Item = RECORD
      priority: INTEGER;
      value: INTEGER
    END;

    Queue* = RECORD(PQ.Queue)
      items: ARRAY MaxSize OF Item
    END;

  VAR q: Queue; ids: ARRAY 201 OF INTEGER;

  PROCEDURE Swap(a, b: INTEGER);
    VAR tmp: Item;
  BEGIN tmp := q.items[a]; q.items[a] := q.items[b]; q.items[b] := tmp;
    ids[q.items[a].value] := a; ids[q.items[b].value] := b; (*update index by value array*)
  END Swap;

  PROCEDURE GetPriority(i: INTEGER): INTEGER;
    RETURN q.items[i].priority
  END GetPriority;

  PROCEDURE Copy(a, b: INTEGER);
  BEGIN q.items[b] := q.items[a];
    ids[q.items[b].value] := b (*update index by value array*)
  END Copy;

  PROCEDURE Enqueue(priority, value: INTEGER);
  BEGIN
    q.items[q.count].priority := priority; q.items[q.count].value := value;
    ids[q.items[q.count].value] := q.count; PQ.Enqueue(q)
  END Enqueue;

  PROCEDURE Remove(value: INTEGER);
      VAR x: INTEGER;
  BEGIN x := ids[value]; ids[value] := -1; PQ.Remove(q, x)
  END Remove;

  PROCEDURE Dequeue;
  BEGIN ASSERT(q.count > 0); ids[q.items[0].value] := -1; PQ.Dequeue(q)
  END Dequeue;

  PROCEDURE UpdatePriority(priority, value: INTEGER);
    VAR x: INTEGER;
  BEGIN x := ids[value]; q.items[x].priority := priority; PQ.UpdatePriority(q, x)
  END UpdatePriority;

  PROCEDURE Check;
    VAR i: INTEGER;
  BEGIN
    FOR i := 0 TO LEN(ids)-1 DO
      ASSERT((ids[i] = -1) OR (ids[i] >= 0) & (ids[i] < q.count) & (i = q.items[ids[i]].value))
    END;
    FOR i := 1 TO q.count-1 DO ASSERT(q.items[(i-1) DIV 2].priority <= q.items[i].priority) END
  END Check;

  PROCEDURE run*;
    VAR i: INTEGER;
  BEGIN FOR i := 0 TO LEN(ids)-1 DO ids[i] := -1 END;
    PQ.Init(q); q.Swap := Swap; q.GetPriority := GetPriority; q.Copy := Copy;
    Enqueue(30, 100);
    Enqueue(10, 200);
    Enqueue(20, 1);
    Enqueue(20, 2);
    Enqueue(20, 3);
    Enqueue(20, 4);
    UpdatePriority(15, 2);
    Remove(3);

    WHILE q.count > 0 DO Check;
      Out.String("Priority: "); Out.Int(q.items[0].priority, 0);
      Out.String(" -> Value: "); Out.Int(q.items[0].value, 0);
      Out.Ln;
      Dequeue
    END;
    Check
  END run;

END TestPQ.

Oberon.Batch
  OM4P.Compile PriorityQueue.Mod/s TestPQ.Mod/s~
  System.Free TestPQ PriorityQueue~
~

TestPQ.run
Priority: 10 -> Value: 200
Priority: 15 -> Value: 2
Priority: 20 -> Value: 4
Priority: 20 -> Value: 1
Priority: 30 -> Value: 100
