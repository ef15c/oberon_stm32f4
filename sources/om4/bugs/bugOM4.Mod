MODULE bugOM4;
  IMPORT SYSTEM, UT := UTHash2, Log := SystemLog;

  TYPE MyItemDesc = RECORD(UT.IntItemDesc) c: CHAR END;
    MyItem = POINTER TO MyItemDesc;

  VAR h: UT.Hash;

  PROCEDURE NewInt(): UT.Item;
    VAR n!: MyItem;
  BEGIN NEW(n)
    RETURN n
  END NewInt;

  PROCEDURE ClearInt(i: UT.Item);
  BEGIN CLEAR(i(MyItem)^)
  END ClearInt;

  PROCEDURE ShowTagR(i: UT.ItemDesc);
    VAR tag: INTEGER;
  BEGIN SYSTEM.GET(SYSTEM.ADR(tag) - 4, tag); Log.DebugHex("tag UT.ItemDesc", tag)
  END ShowTagR;

  PROCEDURE ShowTag(i: UT.Item);
    VAR tag: INTEGER;
  BEGIN SYSTEM.GET(ORD(i) - 8, tag); Log.DebugHex("tag UT.Item", tag);
    ShowTagR(i^)
  END ShowTag;

  PROCEDURE p*;
    VAR i!: MyItem; t!: UT.Item; k!: MyItemDesc;
  BEGIN
    t := UT.NewItem(h); i := t(MyItem); ShowTag(i); ShowTagR(i^);
    i.key := 1; i.c := "a"; UT.Add(h, i);
    t := UT.NewItem(h); i := t(MyItem); i.key := 0; i.c := "b"; UT.Add(h, i);
    t := UT.NewItem(h); i := t(MyItem); i.key := -1; i.c := "c"; UT.Add(h, i);
    k.key := -1; t := UT.Find(h, k); Log.DebugChar("c-1", t(MyItem).c);
  END p;

BEGIN UT.InitIntHash(h, NewInt, ClearInt)
END bugOM4.

Oberon.Batch
  OM4P.Compile bugOM4.Mod/s~
  System.Free bugOM4 UTHash2~
~

bugOM4.p
tag UT.Item =  D021B150
tag UT.ItemDesc =  D021B150
tag UT.ItemDesc =  D021B150

OM4Tool.DecObj bugOM4.m4c
decode bugOM4.m4c
bugOM4 438B51FB   2    764
imports:
	UTHash2 147C7898
	SystemLog 010F4765
	Math 7B5147FE
type descriptors
 00000020 01003001 00000001 FFFFFFFF 0000000C 00000008 00000004 00000000 FFFFFFFF
strings
tag UT.ItemDesc|tag UT.Item|c-1|
data    28
code
commands:
	p 000000A4
entries
 00000216 000000A4
pointer refs
     8     4     0
fixP =  00000230
fixV =  00000218
fixC =  00000220
fixT =  00000002
entry =  00000216
 00000000       231	     B081	SUB SP SP #4
 00000002       231	     B500	PUSH LR
 00000004       248	     A801	ADD R0 SP #4
 00000006       248	 10000003	MOV R1 lower 16-bits base(0), next at  00000000
 0000000A       248	 00000000	MOVT R1 higher 16-bits const + 0
 0000000E       248	     DF00	SVC #0
 00000010       259	     9801	LDR R0 [ SP + 4 ]
 00000012       259	 F85DEB04	LDR LR [ SP ] + 4
 00000016       259	     B001	ADD SP SP #4
 00000018       259	     4770	BX LR
 0000001A       308	     B401	PUSH R0
 0000001C       308	     B500	PUSH LR
 0000001E       328	     9801	LDR R0 [ SP + 4 ]
 00000020       328	     2800	CMP R0 #0
 00000022       328	     D00A	BEQ #20, goes to  0000003A
 00000024       328	 F8501C08	LDR R1 [ R0 -  8 ]
 00000028       328	     6889	LDR R1 [ R1 + 8 ]
 0000002A       328	 20000012	MOV R2 lower 16-bits base(0), next at  00000006
 0000002E       328	 00000000	MOVT R2 higher 16-bits const + 0
 00000032       328	     428A	CMP R2 R1
 00000034       328	     BF18	IT NE
 00000036       328	 EC002482	TrapNE 2 at pos 328
 0000003A       334	     2106	MOVS R1 #6
 0000003C       334	     2200	MOVS R2 #0
 0000003E       334	 F8402B04	STR R2 [ R0 ] + 4
 00000042       334	     1E49	SUBS R1 R1 #1
 00000044       334	     D1FB	BNE #-10, goes to  0000003E
 00000046       334	 F85DEB04	LDR LR [ SP ] + 4
 0000004A       334	     B001	ADD SP SP #4
 0000004C       334	     4770	BX LR
 0000004E       411	     B081	SUB SP SP #4
 00000050       411	     B403	PUSH R0 R1
 00000052       411	     B500	PUSH LR
 00000054       444	     A803	ADD R0 SP #12
 00000056       447	     1F00	SUBS R0 R0 #4
 00000058       453	     6800	LDR R0 [ R0 + 0 ]
 0000005A       453	     9003	STR R0 [ SP + 12 ]
 0000005C       485	 00000019	MOV R0 lower 16-bits base(0), next at  0000002A
 00000060       485	 00000024	MOVT R0 higher 16-bits const + 36
 00000064       485	     2110	MOVS R1 #16
 00000066       490	     9A03	LDR R2 [ SP + 12 ]
 00000068       494	 20100034	BL Mod(  2) proc(1)
 0000006C       494	 F85DEB04	LDR LR [ SP ] + 4
 00000070       494	     B003	ADD SP SP #12
 00000072       494	     4770	BX LR
 00000074       566	     B081	SUB SP SP #4
 00000076       566	     B401	PUSH R0
 00000078       566	     B500	PUSH LR
 0000007A       590	     9801	LDR R0 [ SP + 4 ]
 0000007C       593	     3808	SUBS R0 R0 #8
 0000007E       599	     6800	LDR R0 [ R0 + 0 ]
 00000080       599	     9002	STR R0 [ SP + 8 ]
 00000082       627	 00000013	MOV R0 lower 16-bits base(0), next at  0000005C
 00000086       627	 00000034	MOVT R0 higher 16-bits const + 52
 0000008A       627	     210C	MOVS R1 #12
 0000008C       632	     9A02	LDR R2 [ SP + 8 ]
 0000008E       633	 20100013	BL Mod(  2) proc(1)
 00000092       650	     9801	LDR R0 [ SP + 4 ]
 00000094       650	 F8501C08	LDR R1 [ R0 -  8 ]
 00000098       654	 F7FFFFD9	BL #-78, goes to  0000004E
 0000009C       654	 F85DEB04	LDR LR [ SP ] + 4
 000000A0       654	     B002	ADD SP SP #8
 000000A2       654	     4770	BX LR
 000000A4       735	     B088	SUB SP SP #32
 000000A6       735	     B500	PUSH LR
 000000A8       762	 00000054	MOV R0 lower 16-bits base(0), next at  00000000
 000000AC       762	 00000000	MOVT R0 higher 16-bits var + 0
 000000B0       762	 11000017	MOV R1 lower 16-bits base(1), next at  00000082
 000000B4       762	 00000002	MOVT R1 higher 16-bits const(2)
 000000B8       763	 10700015	BL Mod(  1) proc(7)
 000000BC       763	     9002	STR R0 [ SP + 8 ]
 000000BE       778	     9802	LDR R0 [ SP + 8 ]
 000000C0       778	     2800	CMP R0 #0
 000000C2       778	     D00A	BEQ #20, goes to  000000DA
 000000C4       778	 F8501C08	LDR R1 [ R0 -  8 ]
 000000C8       778	     6889	LDR R1 [ R1 + 8 ]
 000000CA       778	 2000000D	MOV R2 lower 16-bits base(0), next at  000000B0
 000000CE       778	 00000000	MOVT R2 higher 16-bits const + 0
 000000D2       778	     428A	CMP R2 R1
 000000D4       778	     BF18	IT NE
 000000D6       778	 EC0060A2	TrapNE 2 at pos 778
 000000DA       779	     9001	STR R0 [ SP + 4 ]
 000000DC       790	     9801	LDR R0 [ SP + 4 ]
 000000DE       791	 F7FFFFC9	BL #-110, goes to  00000074
 000000E2       804	     9801	LDR R0 [ SP + 4 ]
 000000E4       804	 F8501C08	LDR R1 [ R0 -  8 ]
 000000E8       805	 F7FFFFB1	BL #-158, goes to  0000004E
 000000EC       813	     9801	LDR R0 [ SP + 4 ]
 000000EE       821	     2101	MOVS R1 #1
 000000F0       821	     6101	STR R1 [ R0 + 16 ]
 000000F2       825	     9801	LDR R0 [ SP + 4 ]
 000000F4       833	     2161	MOVS R1 #97
 000000F6       833	     7501	STRB R1 [ R0 + 20 ]
 000000F8       843	 00000028	MOV R0 lower 16-bits base(0), next at  000000A8
 000000FC       843	 00000000	MOVT R0 higher 16-bits var + 0
 00000100       843	 1100001B	MOV R1 lower 16-bits base(1), next at  000000CA
 00000104       843	 00000002	MOVT R1 higher 16-bits const(2)
 00000108       846	     9A01	LDR R2 [ SP + 4 ]
 0000010A       847	 11200029	BL Mod(  1) proc(18)
 0000010E       870	 0000000B	MOV R0 lower 16-bits base(0), next at  000000F8
 00000112       870	 00000000	MOVT R0 higher 16-bits var + 0
 00000116       870	 1100000B	MOV R1 lower 16-bits base(1), next at  00000100
 0000011A       870	 00000002	MOVT R1 higher 16-bits const(2)
 0000011E       871	 1070000A	BL Mod(  1) proc(7)
 00000122       871	     9002	STR R0 [ SP + 8 ]
 00000124       886	     9802	LDR R0 [ SP + 8 ]
 00000126       886	     2800	CMP R0 #0
 00000128       886	     D00A	BEQ #20, goes to  00000140
 0000012A       886	 F8501C08	LDR R1 [ R0 -  8 ]
 0000012E       886	     6889	LDR R1 [ R1 + 8 ]
 00000130       886	 2000000D	MOV R2 lower 16-bits base(0), next at  00000116
 00000134       886	 00000000	MOVT R2 higher 16-bits const + 0
 00000138       886	     428A	CMP R2 R1
 0000013A       886	     BF18	IT NE
 0000013C       886	 EC006762	TrapNE 2 at pos 886
 00000140       887	     9001	STR R0 [ SP + 4 ]
 00000142       891	     9801	LDR R0 [ SP + 4 ]
 00000144       899	     2100	MOVS R1 #0
 00000146       899	     6101	STR R1 [ R0 + 16 ]
 00000148       903	     9801	LDR R0 [ SP + 4 ]
 0000014A       911	     2162	MOVS R1 #98
 0000014C       911	     7501	STRB R1 [ R0 + 20 ]
 0000014E       921	 00000020	MOV R0 lower 16-bits base(0), next at  0000010E
 00000152       921	 00000000	MOVT R0 higher 16-bits var + 0
 00000156       921	 11000013	MOV R1 lower 16-bits base(1), next at  00000130
 0000015A       921	 00000002	MOVT R1 higher 16-bits const(2)
 0000015E       924	     9A01	LDR R2 [ SP + 4 ]
 00000160       925	 11200021	BL Mod(  1) proc(18)
 00000164       948	 0000000B	MOV R0 lower 16-bits base(0), next at  0000014E
 00000168       948	 00000000	MOVT R0 higher 16-bits var + 0
 0000016C       948	 1100000B	MOV R1 lower 16-bits base(1), next at  00000156
 00000170       948	 00000002	MOVT R1 higher 16-bits const(2)
 00000174       949	 1070000A	BL Mod(  1) proc(7)
 00000178       949	     9002	STR R0 [ SP + 8 ]
 0000017A       964	     9802	LDR R0 [ SP + 8 ]
 0000017C       964	     2800	CMP R0 #0
 0000017E       964	     D00A	BEQ #20, goes to  00000196
 00000180       964	 F8501C08	LDR R1 [ R0 -  8 ]
 00000184       964	     6889	LDR R1 [ R1 + 8 ]
 00000186       964	 2000000D	MOV R2 lower 16-bits base(0), next at  0000016C
 0000018A       964	 00000000	MOVT R2 higher 16-bits const + 0
 0000018E       964	     428A	CMP R2 R1
 00000190       964	     BF18	IT NE
 00000192       964	 EC007442	TrapNE 2 at pos 964
 00000196       965	     9001	STR R0 [ SP + 4 ]
 00000198       969	     9801	LDR R0 [ SP + 4 ]
 0000019A       978	 F05F31FF	MOVS R1 #-1
 0000019E       978	     6101	STR R1 [ R0 + 16 ]
 000001A0       982	     9801	LDR R0 [ SP + 4 ]
 000001A2       990	     2163	MOVS R1 #99
 000001A4       990	     7501	STRB R1 [ R0 + 20 ]
 000001A6      1000	 00000021	MOV R0 lower 16-bits base(0), next at  00000164
 000001AA      1000	 00000000	MOVT R0 higher 16-bits var + 0
 000001AE      1000	 11000014	MOV R1 lower 16-bits base(1), next at  00000186
 000001B2      1000	 00000002	MOVT R1 higher 16-bits const(2)
 000001B6      1003	     9A01	LDR R2 [ SP + 4 ]
 000001B8      1004	 11200022	BL Mod(  1) proc(18)
 000001BC      1021	 F05F30FF	MOVS R0 #-1
 000001C0      1021	     9007	STR R0 [ SP + 28 ]
 000001C2      1037	 0000000E	MOV R0 lower 16-bits base(0), next at  000001A6
 000001C6      1037	 00000000	MOVT R0 higher 16-bits var + 0
 000001CA      1037	 1100000E	MOV R1 lower 16-bits base(1), next at  000001AE
 000001CE      1037	 00000002	MOVT R1 higher 16-bits const(2)
 000001D2      1040	     AA03	ADD R2 SP #12
 000001D4      1040	 30000005	MOV R3 lower 16-bits base(0), next at  000001CA
 000001D8      1040	 00000000	MOVT R3 higher 16-bits const + 0
 000001DC      1041	 10500012	BL Mod(  1) proc(5)
 000001E0      1041	     9002	STR R0 [ SP + 8 ]
 000001E2      1062	 00000007	MOV R0 lower 16-bits base(0), next at  000001D4
 000001E6      1062	 00000040	MOVT R0 higher 16-bits const + 64
 000001EA      1062	     2104	MOVS R1 #4
 000001EC      1072	     9A02	LDR R2 [ SP + 8 ]
 000001EE      1072	     2A00	CMP R2 #0
 000001F0      1072	     D00A	BEQ #20, goes to  00000208
 000001F2      1072	 F8523C08	LDR R3 [ R2 -  8 ]
 000001F6      1072	     689B	LDR R3 [ R3 + 8 ]
 000001F8      1072	 4000000B	MOV R4 lower 16-bits base(0), next at  000001E2
 000001FC      1072	 00000000	MOVT R4 higher 16-bits const + 0
 00000200      1072	     429C	CMP R4 R3
 00000202      1072	     BF18	IT NE
 00000204      1072	 EC008302	TrapNE 2 at pos 1072
 00000208      1075	     7D12	LDRB R2 [ R2 + 20 ]
 0000020A      1076	 20400017	BL Mod(  2) proc(4)
 0000020E      1080	 F85DEB04	LDR LR [ SP ] + 4
 00000212      1080	     B008	ADD SP SP #32
 00000214      1080	     4770	BX LR
 00000216      1088	     B500	PUSH LR
 00000218      1110	 0000002B	MOV R0 lower 16-bits base(0), next at  000001C2
 0000021C      1110	 00000000	MOVT R0 higher 16-bits var + 0
 00000220      1110	 11000014	MOV R1 lower 16-bits base(1), next at  000001F8
 00000224      1110	 00000002	MOVT R1 higher 16-bits const(2)
 00000228      1118	 F2AF222B	ADR R2 L 00000001
 0000022C      1128	 F2AF2315	ADR R3 L 0000001B
 00000230      1130	 10E00013	BL Mod(  1) proc(14)
 00000234      1140	 F85DEB04	LDR LR [ SP ] + 4
 00000238      1140	     4770	BX LR
