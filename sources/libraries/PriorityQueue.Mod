MODULE PriorityQueue;

  TYPE
  Queue* = RECORD
    count*: INTEGER;
    GetPriority*: PROCEDURE(i: INTEGER): INTEGER;
    Swap*: PROCEDURE(i, j: INTEGER);
    Copy*: PROCEDURE(i, j: INTEGER);
  END;

  PROCEDURE Init*(VAR q: Queue);
  BEGIN
    q.count := 0
  END Init;

  PROCEDURE SiftUp(VAR q: Queue; idx: INTEGER);
    VAR parent: INTEGER;
  BEGIN
    parent := (idx - 1) DIV 2;
    WHILE (idx > 0) & (q.GetPriority(idx) < q.GetPriority(parent)) DO
      q.Swap(idx, parent);
      idx := parent;
      parent := (idx - 1) DIV 2
    END
  END SiftUp;

  PROCEDURE SiftDown(VAR q: Queue; idx: INTEGER);
    VAR left, right, smallest: INTEGER;
      done: BOOLEAN;
  BEGIN
    done := FALSE;
    WHILE ~done DO
      left := 2 * idx + 1;
      right := 2 * idx + 2;
      smallest := idx;
      IF (left < q.count) & (q.GetPriority(left) < q.GetPriority(smallest)) THEN
        smallest := left
      END;
      IF (right < q.count) & (q.GetPriority(right) < q.GetPriority(smallest)) THEN
        smallest := right
      END;
      IF smallest # idx THEN q.Swap(idx, smallest); idx := smallest
      ELSE done := TRUE
      END
    END
  END SiftDown;

  (* Inserts an item. *)
  PROCEDURE Enqueue*(VAR q: Queue);
  BEGIN INC(q.count); SiftUp(q, q.count - 1)
  END Enqueue;

  PROCEDURE UpdatePriority*(VAR q: Queue; x: INTEGER);
  BEGIN
    IF (x > 0) & (q.GetPriority(x) < q.GetPriority((x - 1) DIV 2)) THEN
      SiftUp(q, x)
    ELSE SiftDown(q, x)
    END
  END UpdatePriority;

  (* Removes the item located at the given index. *)
  PROCEDURE Remove*(VAR q: Queue; x: INTEGER);
  BEGIN DEC(q.count);
    IF x < q.count THEN q.Copy(q.count, x); UpdatePriority(q, x) END
  END Remove;

  (* Removes the highest-priority (lowest key) item. *)
  PROCEDURE Dequeue*(VAR q: Queue);
  BEGIN Remove(q, 0)
  END Dequeue;

END PriorityQueue.
