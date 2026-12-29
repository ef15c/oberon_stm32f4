MODULE UTHash2;
  IMPORT SYSTEM, CRC32;
  (*
  Copyright (c) 2003-2022, Troy D. Hanson  https://troydhanson.github.io/uthash/
  All rights reserved.

  Oberon adaptation by C. Schoffit 22.01.25
  Redistribution and use in source and binary forms, with or without
  modification, are permitted provided that the following conditions are met:

      * Redistributions of source code must retain the above copyright
        notice, this list of conditions and the following disclaimer.

  THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS
  IS" AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED
  TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A
  PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT OWNER
  OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL,
  EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO,
  PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR
  PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF
  LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING
  NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS
  SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.*)

  CONST SIGNATURE = 0A0111FE1H; BKT_CAPACITY_THRESH = 15; (* expand when bucket count reaches *)

  TYPE Item* = POINTER TO ItemDesc;

    Bucket = RECORD
      head: INTEGER; (*pointer to hash hidden from GC*)
      count: INTEGER;

      (* expand_mult is normally set to 0. In this situation, the max chain length
       * threshold is enforced at its default value, BKT_CAPACITY_THRESH. (If
       * the bucket's chain exceeds this length, bucket expansion is triggered).
       * However, setting expand_mult to a non-zero value delays bucket expansion
       * (that would be triggered by additions to this particular bucket)
       * until its chain length reaches a *multiple* of BKT_CAPACITY_THRESH.
       * (The multiplier is simply expand_mult+1). The whole idea of this
       * multiplier is to reduce bucket expansions, since they are expensive, in
       * situations where we know that a particular bucket tends to be overused.
       * It is better to let its chain length grow to a longer yet-still-bounded
       * value, than to do an O(n) bucket expansion too often.
       *)
      expand_mult: INTEGER
    END;

    Table = POINTER TO TableDesc;
    TableDesc = RECORD
      num_items: INTEGER;
      tail: Item; (* tail in app order, for fast append *)

     (* in an ideal situation (all buckets used equally), no bucket would have
      * more than ceil(#items/#buckets) items. that's the ideal chain length.*)
      ideal_chain_maxlen: INTEGER;

      (* nonideal_items is the number of items in the hash whose chain position
       * exceeds the ideal chain maxlen. these items pay the penalty for an uneven
       * hash distribution; reaching them in a chain traversal takes >ideal steps*)
      nonideal_items: INTEGER;

      (* ineffective expands occur when a bucket doubling was performed, but
       * afterward, more than half the items in the hash had nonideal chain
       * positions. If this happens on two consecutive expansions we inhibit any
       * further expansion, as it's not helping; this happens when the hash
       * function isn't a good fit for the key domain. When expansion is inhibited
       * the hash will still work, albeit no longer in constant time.*)
      nof_ineff_expands: INTEGER; noexpand: BOOLEAN;

      next: Table (* used for chaining free tables in freelist *)
    END;

    Table1 = POINTER TO Table1Desc;
    Table1Desc = RECORD(TableDesc) buckets: ARRAY LSL(1, 10) OF Bucket END;
    Table2 = POINTER TO Table2Desc;
    Table2Desc = RECORD(TableDesc) buckets: ARRAY LSL(1, 11) OF Bucket END;
    Table3 = POINTER TO Table3Desc;
    Table3Desc = RECORD(TableDesc) buckets: ARRAY LSL(1, 12) OF Bucket END;
    Table4 = POINTER TO Table4Desc;
    Table4Desc = RECORD(TableDesc) buckets: ARRAY LSL(1, 13) OF Bucket END;

    Handle = RECORD
      prev, (* prev element in app order  *) next (* next element in app order *): Item;
      prev_in_bkt (* previous element in bucket order *), next_in_bkt (* next element in bucket order *): Item;
    END;

    ItemDesc* = RECORD hh: Handle END;

    HashProc* = PROCEDURE(key: ItemDesc): INTEGER;
    EqualProc* = PROCEDURE(a, b: ItemDesc): BOOLEAN;
    NewProc* = PROCEDURE(): Item;
    ClearProc* = PROCEDURE(i: Item);

    Hash* = RECORD
      tbl: Table; head*, free: Item;
      getHash: HashProc; isEqual: EqualProc; New: NewProc; clear: ClearProc
    END;

    IntItem* = POINTER TO IntItemDesc;
    IntItemDesc* = RECORD(ItemDesc) key*: INTEGER END;

    LongintItem* = POINTER TO LongintItemDesc;
    LongintItemDesc* = RECORD(ItemDesc) key*: LONGINT END;

  VAR freetable1list: Table1; freetable2list: Table2; freetable3list: Table3; freetable4list: Table4;

  PROCEDURE FIND_IN_BKT(tbl: Table; bucket: Bucket; key: ItemDesc; hashval: INTEGER; isEqual: EqualProc): Item;
    VAR out! : Item; count: INTEGER;
    (* iterate over items in a known bucket to find desired item *)
  BEGIN out := SYSTEM.VAL(Item, bucket.head); count := 0;
    WHILE (out # NIL) & ~isEqual(out^, key) DO INC(count); out := out.hh.next_in_bkt END;
    ASSERT((out # NIL) OR (count = bucket.count))
    RETURN out
  END FIND_IN_BKT;

  PROCEDURE FIND_BYHASHVALUE(h: Hash; key: ItemDesc; hashval: INTEGER): Item;
    VAR out!: Item; hf_bkt: INTEGER; tbl!: Table;
  BEGIN out := NIL;
    IF h.head # NIL THEN tbl := h.tbl;
      CASE tbl OF Table1: hf_bkt := hashval MOD LEN(tbl.buckets); out := FIND_IN_BKT(tbl, tbl.buckets[hf_bkt], key, hashval, h.isEqual)
      | Table2: hf_bkt := hashval MOD LEN(tbl.buckets); out := FIND_IN_BKT(tbl, tbl.buckets[hf_bkt], key, hashval, h.isEqual)
      | Table3: hf_bkt := hashval MOD LEN(tbl.buckets); out := FIND_IN_BKT(tbl, tbl.buckets[hf_bkt], key, hashval, h.isEqual)
      | Table4: hf_bkt := hashval MOD LEN(tbl.buckets); out := FIND_IN_BKT(tbl, tbl.buckets[hf_bkt], key, hashval, h.isEqual)
      | Table: ASSERT(FALSE)
      END
    END

    RETURN out
  END FIND_BYHASHVALUE;

  PROCEDURE  Find*(h: Hash; key: ItemDesc): Item;
    VAR out!: Item; hf_hashv: INTEGER;
  BEGIN out := NIL;
    IF h.head # NIL THEN out := FIND_BYHASHVALUE(h, key, h.getHash(key)) END
    RETURN out
  END Find;

  PROCEDURE Next*(elt: Item): Item;
    RETURN elt.hh.next
  END Next;

  PROCEDURE FREE(VAR h: Hash; elt: Item);
  BEGIN ASSERT((elt.hh.prev_in_bkt = NIL) & (elt.hh.next_in_bkt = NIL)); (*elt must not be assigned to a table*)
    elt.hh.next := h.free; h.free := elt
  END FREE;

  PROCEDURE NewItem*(VAR h: Hash): Item;
    VAR i!: Item;
  BEGIN IF h.free = NIL THEN i := h.New() ELSE i := h.free; h.free := i.hh.next; h.clear(i) END
    RETURN i
  END NewItem;

  PROCEDURE Reset*(VAR h: Hash);
  BEGIN h.head := NIL; h.free := NIL
  END Reset;

  PROCEDURE Init*(VAR h: Hash; gh: HashProc; e: EqualProc; n: NewProc; c: ClearProc);
  BEGIN Reset(h); h.getHash := gh; h.isEqual := e; h.New := n; h.clear := c
  END Init;

  PROCEDURE HashString*(str: ARRAY OF CHAR): INTEGER;
    VAR w, i: INTEGER;
  BEGIN CRC32.reset; i := 0;
    WHILE (str[i] # 0X) & (i < LEN(str)) DO w := w*100H; INC(w, ORD(str[i])); INC(i);
      IF i MOD 4 = 0 THEN CRC32.write(w); w := 0 END
    END;
    IF i MOD 4 # 0 THEN
      REPEAT w := w*100H; INC(i) UNTIL i MOD 4 = 0;
      CRC32.write(w)
    END

    RETURN CRC32.read()
  END HashString;

  PROCEDURE HashIntArray*(a: ARRAY OF INTEGER): INTEGER;
    VAR i: INTEGER;
  BEGIN CRC32.reset;
    FOR i := 0 TO LEN(a) - 1 DO CRC32.write(a[i]) END
    RETURN CRC32.read()
  END HashIntArray;

  PROCEDURE getIntHash*(k: ItemDesc): INTEGER;
  BEGIN CRC32.reset; CRC32.write(k(IntItemDesc).key)
    RETURN CRC32.read()
  END getIntHash;

  PROCEDURE isIntEqual*(a, b: ItemDesc): BOOLEAN;
    RETURN a(IntItemDesc).key = b(IntItemDesc).key
  END isIntEqual;

  PROCEDURE  FindInt*(h: Hash; key: INTEGER): IntItem;
    VAR f!: Item; ki!: IntItemDesc;
  BEGIN CLEAR(ki); ki.key := key; f := Find(h, ki)
    RETURN f(IntItem)
  END FindInt;

(*callback procedures templates
  PROCEDURE NewInt(): UTHash2.Item;
    VAR n!: MyIntItem;
  BEGIN NEW(n)
    RETURN n
  END NewInt;

  PROCEDURE ClearInt(i: UTHash2.Item);
  BEGIN CLEAR(i(MyIntItem)^)
  END ClearInt;
*)

  PROCEDURE InitIntHash*(VAR h: Hash; n: NewProc; c: ClearProc);
  BEGIN Init(h, getIntHash, isIntEqual, n, c)
  END InitIntHash;

  PROCEDURE getLongintHash*(key: ItemDesc): INTEGER;
  BEGIN CRC32.reset;
    CASE key OF LongintItemDesc: CRC32.write(key.key); CRC32.write(LSR(key.key, 32))
    | ItemDesc: ASSERT(FALSE)
    END
    RETURN CRC32.read()
  END getLongintHash;

  PROCEDURE isLongintEqual(a, b: ItemDesc): BOOLEAN;
    RETURN a(LongintItemDesc).key = b(LongintItemDesc).key
  END isLongintEqual;

  PROCEDURE  FindLongint*(h: Hash; key: LONGINT): LongintItem;
    VAR f!: Item; kli!: LongintItemDesc;
  BEGIN CLEAR(kli); kli.key := key; f := Find(h, kli)
    RETURN f(LongintItem)
  END FindLongint;

  PROCEDURE NewLongint(): Item;
    VAR n!: LongintItem;
  BEGIN NEW(n)
    RETURN n
  END NewLongint;

  PROCEDURE ClearLongint(i: Item);
  BEGIN CLEAR(i(LongintItem)^)
  END ClearLongint;

  PROCEDURE InitLongintHash*(VAR h: Hash);
  BEGIN Init(h, getLongintHash, isLongintEqual, NewLongint, ClearLongint)
  END InitLongintHash;

  PROCEDURE MAKE_TABLE(VAR h: Hash);
    VAR tbl!: Table1;
  BEGIN 
    IF freetable1list = NIL THEN NEW(tbl)
    ELSE tbl := freetable1list; freetable1list := freetable1list.next(Table1)
    END;
    h.tbl := tbl; tbl.tail := h.head; tbl.next := NIL
  END MAKE_TABLE;

  (** Bucket expansion has the effect of doubling the number of buckets
   * and redistributing the items into the new buckets. Ideally the
   * items will distribute more or less evenly into the new buckets
   * (the extent to which this is true is a measure of the quality of
   * the hash function as it applies to the key domain).
   *
   * With the items distributed into more buckets, the chain length
   * (item count) in each bucket is reduced. Thus by expanding buckets
   * the hash keeps a bound on the chain length. This bounded chain
   * length is the essence of how a hash provides constant time lookup.
   *
   * The calculation of tbl.ideal_chain_maxlen below deserves some
   * explanation. First, keep in mind that we're calculating the ideal
   * maximum chain length based on the *new* (doubled) bucket count.
   * In fractions this is just n/b (n=number of items, b=new num buckets).
   * Since the ideal chain length is an integer, we want to calculate
   * ceil(n/b). We don't depend on floating point arithmetic in this
   * hash, so to calculate ceil(n/b) with integers we could write
   *
   *      ceil(n/b) = (n/b) + ((n%b)?1:0) = ((n+(b-1))/b)
   *
   *)

  PROCEDURE EXPAND_BUCKETS(VAR h: Hash);
    VAR tbl!: Table; tbl2!: Table2; tbl3!: Table3; tbl4!: Table4;

    PROCEDURE expandTable(VAR h: Hash; tbl: Table; VAR bkts: ARRAY OF Bucket; newTbl: Table; VAR newBkts: ARRAY OF Bucket);
      VAR he_bkt, i: INTEGER;
        he_t!, he_nxt!: Item;

        PROCEDURE addToNewBucket(VAR h: Hash; newTbl: Table; he_t: Item; VAR newBkt: Bucket);
          VAR newHead!: Item;
        BEGIN INC(newBkt.count);
          IF newBkt.count > newTbl.ideal_chain_maxlen THEN INC(newTbl.nonideal_items);
            IF newBkt.count > newBkt.expand_mult * newTbl.ideal_chain_maxlen THEN INC(newBkt.expand_mult) END
          END;
          newHead := SYSTEM.VAL(Item, newBkt.head); he_t.hh.prev_in_bkt := NIL; he_t.hh.next_in_bkt := newHead;
          IF newHead # NIL THEN  newHead.hh.prev_in_bkt := he_t END;
          newBkt.head := SYSTEM.VAL(INTEGER, he_t); h.tbl := newTbl; INC(newTbl.num_items)
        END addToNewBucket;

    BEGIN newTbl.nof_ineff_expands := tbl.nof_ineff_expands; newTbl.next := NIL;
      newTbl.ideal_chain_maxlen :=  (tbl.num_items + (LEN(newBkts) - 1)) DIV LEN(newBkts);
      newTbl.nonideal_items := 0; newTbl.tail := tbl.tail;
      FOR i := 0 TO LEN(bkts)-1 DO he_t := SYSTEM.VAL(Item, bkts[i].head);
        WHILE he_t # NIL DO he_nxt := he_t.hh.next_in_bkt;
          he_bkt := h.getHash(he_t^) MOD LEN(newBkts);
          IF he_bkt < 0 THEN INC(he_bkt, LEN(newBkts)) END;
          addToNewBucket(h, newTbl, he_t, newBkts[he_bkt]);
          he_t := he_nxt
        END; bkts[i].head := 0; bkts[i].count := 0; bkts[i].expand_mult := 0
      END;
      IF newTbl.nonideal_items > newTbl.num_items DIV 2 THEN INC(newTbl.nof_ineff_expands) ELSE newTbl.nof_ineff_expands := 0 END;
      newTbl.noexpand := newTbl.nof_ineff_expands > 1;
      tbl.num_items := 0; tbl.tail := NIL; tbl.nof_ineff_expands := 0
    END expandTable;
  BEGIN tbl := h.tbl;
    CASE tbl OF
      Table1:
        IF freetable2list = NIL THEN NEW(tbl2)
        ELSE tbl2 := freetable2list; freetable2list := freetable2list.next(Table2)
        END;
        expandTable(h, tbl, tbl.buckets, tbl2, tbl2.buckets);
        tbl.next := freetable1list; freetable1list := tbl
    | Table2:
        IF freetable3list = NIL THEN NEW(tbl3)
        ELSE tbl3 := freetable3list; freetable3list := freetable3list.next(Table3)
        END;
        expandTable(h, tbl, tbl.buckets, tbl3, tbl3.buckets);
        tbl.next := freetable2list; freetable2list := tbl
    | Table3:
        IF freetable4list = NIL THEN NEW(tbl4)
        ELSE tbl4 := freetable4list; freetable4list := freetable3list.next(Table4)
        END;
        expandTable(h, tbl, tbl.buckets, tbl4, tbl4.buckets);
        tbl.next := freetable3list; freetable3list := tbl
    | Table4: ASSERT(FALSE) (*tbl.noexpand := TRUE*)
    | Table: ASSERT(FALSE)
    END
  END EXPAND_BUCKETS;

  PROCEDURE ADD_TO_BKT(VAR h: Hash; VAR bkt: Bucket; add: Item);
    (* add an item to a bucket *)
    VAR head!: Item;
  BEGIN head := SYSTEM.VAL(Item, bkt.head); INC(bkt.count); add.hh.next_in_bkt := head; add.hh.prev_in_bkt := NIL;
    IF head # NIL THEN head.hh.prev_in_bkt := add END; bkt.head := SYSTEM.VAL(INTEGER, add);
    IF (bkt.count >= (bkt.expand_mult + 1)*BKT_CAPACITY_THRESH) & ~h.tbl.noexpand THEN
      EXPAND_BUCKETS(h)
    END
  END ADD_TO_BKT;

  PROCEDURE ADD_TO_TABLE(VAR h: Hash; add: Item);
    VAR ha_bkt: INTEGER; tbl!: Table; 
  BEGIN tbl := h.tbl; INC(tbl.num_items);
    CASE tbl OF Table1: ha_bkt := h.getHash(add^) MOD LEN(tbl.buckets); ADD_TO_BKT(h, tbl.buckets[ha_bkt], add)
    | Table2: ha_bkt := h.getHash(add^) MOD LEN(tbl.buckets); ADD_TO_BKT(h, tbl.buckets[ha_bkt], add)
    | Table3: ha_bkt := h.getHash(add^) MOD LEN(tbl.buckets); ADD_TO_BKT(h, tbl.buckets[ha_bkt], add)
    | Table4: ha_bkt := h.getHash(add^) MOD LEN(tbl.buckets); ADD_TO_BKT(h, tbl.buckets[ha_bkt], add)
    | Table: ASSERT(FALSE)
    END
  END ADD_TO_TABLE;

  PROCEDURE APPEND_LIST(VAR h: Hash; add: Item);
    VAR ptail!: Item;
  BEGIN add.hh.next := NIL; ptail := h.tbl.tail; add.hh.prev := ptail;
    ptail.hh.next := add; h.tbl.tail := add
  END APPEND_LIST;

  PROCEDURE Add*(VAR h: Hash; add: Item);
  BEGIN
    IF h.head = NIL THEN add.hh.next := NIL; add.hh.prev := NIL; h.head := add; MAKE_TABLE(h)
    ELSE APPEND_LIST(h, add)
    END;
    ADD_TO_TABLE(h, add)
  END Add;

  PROCEDURE DEL_FROM_BKT(tbl: Table; VAR bkt: Bucket; del: Item);
  (* remove an item from a given bucket *)
    VAR bh!: Item;
  BEGIN DEC(bkt.count); bh := SYSTEM.VAL(Item, bkt.head);
    IF bh = del THEN bkt.head := SYSTEM.VAL(INTEGER, del.hh.next_in_bkt) END;
    IF del.hh.prev_in_bkt # NIL THEN del.hh.prev_in_bkt.hh.next_in_bkt := del.hh.next_in_bkt END;
    IF del.hh.next_in_bkt # NIL THEN del.hh.next_in_bkt.hh.prev_in_bkt := del.hh.prev_in_bkt END;
    del.hh.prev_in_bkt  := NIL; del.hh.next_in_bkt := NIL;
  END DEL_FROM_BKT;

  PROCEDURE Delete*(VAR h: Hash; del: Item);
    VAR hd_bkt: INTEGER; tbl!: Table; hashval: INTEGER;
  BEGIN ASSERT(h.head # NIL); tbl := h.tbl;
    hashval := h.getHash(del^);
    CASE tbl OF Table1: hd_bkt := hashval MOD LEN(tbl.buckets); DEL_FROM_BKT(tbl, tbl.buckets[hd_bkt], del);
    | Table2: hd_bkt := hashval MOD LEN(tbl.buckets); DEL_FROM_BKT(tbl, tbl.buckets[hd_bkt], del)
    | Table3: hd_bkt := hashval MOD LEN(tbl.buckets); DEL_FROM_BKT(tbl, tbl.buckets[hd_bkt], del)
    | Table4: hd_bkt := hashval MOD LEN(tbl.buckets); DEL_FROM_BKT(tbl, tbl.buckets[hd_bkt], del)
    | Table: ASSERT(FALSE)
    END; DEC(tbl.num_items);
    IF (del.hh.prev = NIL) & (del.hh.next = NIL) THEN ASSERT(tbl.num_items = 0);
     h.head := NIL; tbl.tail := NIL; tbl.nof_ineff_expands := 0;
      CASE tbl OF
        Table1: tbl.next := freetable1list; freetable1list := tbl
      | Table2: tbl.next := freetable2list; freetable2list := tbl
      | Table3: tbl.next := freetable3list; freetable3list := tbl
      | Table4: tbl.next := freetable4list; freetable4list := tbl
      | Table: ASSERT(FALSE)
      END
    ELSE 
      IF del = tbl.tail THEN tbl.tail := del.hh.prev END;
      IF del.hh.prev # NIL THEN del.hh.prev.hh.next := del.hh.next ELSE h.head := del.hh.next END;
      IF del.hh.next # NIL THEN del.hh.next.hh.prev := del.hh.prev END
    END;
    del.hh.prev := NIL; del.hh.next := NIL; FREE(h, del)
  END Delete;

END UTHash2.

OM4P.Compile UTHash2.Mod/s ~
OM4Tool.DecSym UTHash2.sm4
decode UTHash2.sm4
UTHash2 4FA83492  2
   5 Item [18  form = 7 [19  form = 13 [^9]  exno = 1  extlev = 0  size = 16 { --  12 --   8 --   4 --   0}]]()
   5 ItemDesc [^19]( ->  18)
   5 HashProc [20  form = 10 [^4] ur = 13 ( class = 3# [^19])]()
   5 EqualProc [21  form = 10 [^2] ur = 13 ( class = 3# [^19] class = 3# [^19])]()
   5 NewProc [22  form = 10 [^18] ur = 13 ()]()
   5 ClearProc [23  form = 10 [^9] ur = 13 ( class = 2 [^18])]()
   5 Hash [24  form = 13 [^9]  exno = 2  extlev = 0  size = 28 { --   8 head [^18]   4 --   0}]()
   5 IntItem [25  form = 7 [26  form = 13 [^19]  exno = 3  extlev = 1  size = 20 { key [^4]  16}]]()
   5 IntItemDesc [^26]( ->  25)
   5 LongintItem [27  form = 7 [28  form = 13 [^19]  exno = 4  extlev = 1  size = 24 { key [^14]  16}]]()
   5 LongintItemDesc [^28]( ->  27)
   1 Find [0  form = 10 [^18] ur = 13 ( class = 3# [^19] class = 3# [^24])]       5
   1 Next [0  form = 10 [^18] ur = 4 ( class = 2 [^18])]       6
   1 NewItem [0  form = 10 [^18] ur = 13 ( class = 3 [^24])]       7
   1 Reset [0  form = 10 [^9] ur = 4 ( class = 3 [^24])]       8
   1 Init [0  form = 10 [^9] ur = 4 ( class = 2 [^23] class = 2 [^22] class = 2 [^21] class = 2 [^20] class = 3 [^24])]       9
   1 HashString [0  form = 10 [^4] ur = 4 ( class = 3# [0  form = 12 [^3]  len = -1  size = 8])]      10
   1 HashIntArray [0  form = 10 [^4] ur = 4 ( class = 3# [0  form = 12 [^4]  len = -1  size = 8])]      11
   1 getIntHash [0  form = 10 [^4] ur = 4 ( class = 3# [^19])]      12
   1 isIntEqual [0  form = 10 [^2] ur = 4 ( class = 3# [^19] class = 3# [^19])]      13
   1 FindInt [0  form = 10 [^25] ur = 13 ( class = 2 [^4] class = 3# [^24])]      14
   1 InitIntHash [0  form = 10 [^9] ur = 6 ( class = 2 [^23] class = 2 [^22] class = 3 [^24])]      15
   1 getLongintHash [0  form = 10 [^4] ur = 4 ( class = 3# [^19])]      16
   1 FindLongint [0  form = 10 [^27] ur = 13 ( class = 2 [^14] class = 3# [^24])]      17
   1 InitLongintHash [0  form = 10 [^9] ur = 6 ( class = 3 [^24])]      18
   1 Add [0  form = 10 [^9] ur = 13 ( class = 2 [^18] class = 3 [^24])]      19
   1 Delete [0  form = 10 [^9] ur = 13 ( class = 2 [^18] class = 3 [^24])]      20


OM4Tool.DecObj UTHash2.m4c
