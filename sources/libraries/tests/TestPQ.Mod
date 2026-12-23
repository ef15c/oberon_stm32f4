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
  BEGIN
    tmp := q.items[a];
    q.items[a] := q.items[b];
    q.items[b] := tmp;
    ids[q.items[a].value] := a; ids[q.items[b].value] := b; (*update index by value array*)
  END Swap;

  PROCEDURE GetPriority(i: INTEGER): INTEGER;
    RETURN q.items[i].priority
  END GetPriority;

  PROCEDURE Copy(a, b: INTEGER);
  BEGIN ids[q.items[b].value] := -1;
    q.items[b] := q.items[a];
    ids[q.items[b].value] := b (*update index by value array*)
  END Copy;

  PROCEDURE SetNewItem(priority, value: INTEGER);
  BEGIN
    q.items[q.count].priority := priority;
    q.items[q.count].value := value;
    ids[q.items[q.count].value] := q.count;
  END SetNewItem;

  PROCEDURE Check;
    VAR i: INTEGER;
  BEGIN FOR i := 0 TO LEN(ids)-1 DO ASSERT((ids[i] = -1) OR (i = q.items[ids[i]].value)) END;
  END Check;

  PROCEDURE run*;
    VAR i: INTEGER;
  BEGIN FOR i := 0 TO LEN(ids)-1 DO ids[i] := -1 END;
    PQ.Init(q); q.Swap := Swap; q.GetPriority := GetPriority; q.Copy := Copy;
    SetNewItem(30, 100); PQ.Enqueue(q);
    SetNewItem(10, 200); PQ.Enqueue(q);
    SetNewItem(20, 1); PQ.Enqueue(q);
    SetNewItem(20, 2); PQ.Enqueue(q);
    SetNewItem(20, 3); PQ.Enqueue(q);
    SetNewItem(20, 4); PQ.Enqueue(q);
    PQ.Remove(q, ids[2]); SetNewItem(15, 2); PQ.Enqueue(q);
    PQ.Remove(q, ids[3]);

    WHILE q.count > 0 DO Check;
      Out.String("Priority: "); Out.Int(q.items[0].priority, 0);
      Out.String(" -> Value: "); Out.Int(q.items[0].value, 0);
      Out.Ln;
      PQ.Dequeue(q)
    END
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
