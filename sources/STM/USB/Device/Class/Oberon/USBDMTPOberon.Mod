MODULE USBDMTPOberon;
  IMPORT SYSTEM, BSP, Kernel, FileSystem, FileDir, Files, Log := USBLog, Def := USBDef, USBDMTPDesc, O := USBDMTPOpt, M := USBDMTP;

  CONST STORAGE_ID = 00010001H;
    GROUP_NONE = 0;
    GROUP_FILE = 1;
    GROUP_BMP = 2;

    NOF_RESERVED_SECTORS = (Kernel.BootReservedSize + FileSystem.SectorSize - 1) DIV FileSystem.SectorSize + 2;
    MAX_SECTORS = FileSystem.NofSectors - NOF_RESERVED_SECTORS;
    MAX_CAPACITY = MAX_SECTORS* FileSystem.SectorSize;

  TYPE
    HandleList = POINTER TO HandleListDesc;
    HandleListDesc = RECORD
      next: HandleList; (*points to next handle array in the list*)
      nofh: INTEGER; (*number of handles in this array*)
      handles: ARRAY 1024 OF INTEGER
   END;

  VAR fops*: Def.UserData; Descriptors*: Def.DescriptorGetters; CLASS*: Def.Class;
    count: INTEGER; oPc, opGc, nbo: INTEGER; (*working variables for Get Object Prop List procedures*)
    ohl: HandleList; (*the list of the address of all files in the Oberon filesystem*)
    lohl: HandleList; idx: INTEGER; (*working variables for the file addresses list procedure*)
    FR, FW: Files.File; RR, RW: Files.Rider; (*for retrieving or storing object content*)
    fn: FileDir.FileName;

  PROCEDURE PutNextDataNone(dev: Def.Handle; d: Def.Buffer);
  BEGIN d.length := 0
  END PutNextDataNone;

  PROCEDURE ReceiveNextDataUndefined(d: Def.Buffer; tid: INTEGER; VAR rsp: O.ParamContainer);
  BEGIN ASSERT(FALSE)
  END ReceiveNextDataUndefined;

  PROCEDURE WritePair(VAR d: ARRAY OF CHAR; VAR p: INTEGER; x: INTEGER);
  BEGIN d[p] := CHR(x DIV 10 + ORD("0")); INC(p);
    d[p] := CHR(x MOD 10 + ORD("0")); INC(p)
  END WritePair;

  (*convert an Oberon date to an ISO 8601 date in the format "YYYYMMDDThhmmss"*)
  PROCEDURE DateToString(od: INTEGER; VAR iso: ARRAY OF CHAR);
    VAR l: INTEGER;
  BEGIN l := 0;
    iso[l] := "2"; INC(l); iso[l] := "0"; INC(l);
    WritePair(iso, l, od DIV 4000000H MOD 40H);   (*year*)
    WritePair(iso, l, od DIV 400000H MOD 10H); (*month*)
    WritePair(iso, l, od DIV 20000H MOD 20H);   (*day*)
    iso[l] := "T"; INC(l);
    WritePair(iso, l, od DIV 1000H MOD 20H);   (*hour*)
    WritePair(iso, l, od DIV 40H MOD 40H);  (*min*)
    WritePair(iso, l, od MOD 40H);  (*sec*)
    iso[l] := 0X
  END DateToString;

  PROCEDURE GetExt(name: FileDir.FileName; VAR ext: FileDir.FileName);
    VAR i, l, dp: INTEGER;
  BEGIN l := 0;
    WHILE (l < LEN(name)) & (name[l] # 0X) DO
      IF name[l] = "." THEN dp := l + 1 END;
      INC(l)
    END; DEC(l);
    (*dp holds the position of the first character after the last dot
      l holds the position of the last character of the file name*)
    i := dp; WHILE i <= l DO ext[i - dp] := name[i]; INC(i) END;
    ext[i - dp] := 0X;
  END GetExt;

(*
  PROCEDURE OFByExt(ext: FileDir.FileName): HALFWORD;
    VAR ofc: HALFWORD;
  BEGIN
(*
    IF ext = "m4c" THEN ofc := O.OBJ_FORMAT_EXECUTABLE
    ELSIF ext = "txt" THEN ofc := O.OBJ_FORMAT_TEXT
    ELSIF ext = "bmp" THEN ofc := O.OBJ_FORMAT_BMP
    ELSE *) ofc := O.OBJ_FORMAT_UNDEFINED
(*
    END
*)
    RETURN ofc
  END OFByExt;
*)

  (**
  * @brief  USBD_MTP_Itf_Init
  *         Initialize the file system Layer
  * @param  None
  *)
  PROCEDURE Init;
  END Init;

  (**
  * @brief  USBD_MTP_Itf_DeInit
  *         Uninitialize the file system Layer
  * @param  None
  *)
  PROCEDURE DeInit;
  BEGIN ohl := NIL; FR := NIL; FW := NIL; Files.Set(RR, NIL, 0); Files.Set(RW, NIL, 0)
  END DeInit;

  (**
  * @brief  CloseSession
  *         Release write file
  * @param  None
  *)
  PROCEDURE CloseSession;
  BEGIN FW := NIL; Files.Set(RW, NIL, 0)
  END CloseSession;

  PROCEDURE EventReceived(event: O.ParamContainer);
  BEGIN ohl := NIL; lohl := NIL; idx := 0; (*clear object handles cache*)
  END EventReceived;

  (**
  * @brief  USBD_MTP_Itf_Cancel
  *         Close opened folder/file while cancelling transaction
  * @param  MTP_ResponsePhase: MTP current state
  * @retval None
  *)
  PROCEDURE Cancel(Phase: INTEGER);
  BEGIN FR := NIL; Files.Set(RR, NIL, 0) (* release file *)
  END Cancel;

  PROCEDURE Put0W1p(d: Def.Buffer; p1: INTEGER); (*generic procedure when putting 0W is required*)
  BEGIN Def.PutHalfword(d, 0)
  END Put0W1p;

  PROCEDURE Put0I1p(d: Def.Buffer; p1: INTEGER); (*generic procedure when putting 0 is required*)
  BEGIN Def.PutInteger(d, 0)
  END Put0I1p;

  PROCEDURE Put0S1p(d: Def.Buffer; p1: INTEGER); (*generic procedure when putting 0S is required*)
  BEGIN Def.PutByte(d, 0)
  END Put0S1p;

  PROCEDURE PutVendorExtension(d: Def.Buffer);
  BEGIN O.Put1bString(d, "microsoft.com: 1.0; ")
  END PutVendorExtension;

  PROCEDURE PutDeviceOpsSupported(d: Def.Buffer);
    VAR w: INTEGER;
  BEGIN
    O.BeginArray(d, w);
    Def.PutHalfword(d, O.OP_GET_DEVICE_INFO); Def.PutHalfword(d, O.OP_OPEN_SESSION);
    Def.PutHalfword(d, O.OP_CLOSE_SESSION); Def.PutHalfword(d, O.OP_GET_STORAGE_IDS);
    Def.PutHalfword(d, O.OP_GET_STORAGE_INFO); Def.PutHalfword(d, O.OP_GET_NUM_OBJECTS);
    Def.PutHalfword(d, O.OP_GET_OBJECT_HANDLES); Def.PutHalfword(d, O.OP_GET_OBJECT_INFO);
    Def.PutHalfword(d, O.OP_GET_OBJECT); Def.PutHalfword(d, O.OP_DELETE_OBJECT);
    Def.PutHalfword(d, O.OP_SEND_OBJECT_INFO); Def.PutHalfword(d, O.OP_SEND_OBJECT);
    Def.PutHalfword(d, O.OP_GET_DEVICE_PROP_DESC); Def.PutHalfword(d, O.OP_GET_DEVICE_PROP_VALUE);
    Def.PutHalfword(d, O.OP_SET_OBJECT_PROP_VALUE); Def.PutHalfword(d, O.OP_GET_OBJECT_PROP_VALUE);
    Def.PutHalfword(d, O.OP_GET_OBJECT_PROPS_SUPPORTED);
    Def.PutHalfword(d, O.OP_GET_OBJECT_PROP_DESC);
    Def.PutHalfword(d, O.OP_GET_OBJECT_PROPLIST);
    O.EndArray(d, w, SYSTEM.SIZE(HALFWORD))
  END PutDeviceOpsSupported;

  PROCEDURE PutImageInfo(d: Def.Buffer; oh: INTEGER);
  BEGIN Def.PutInteger(d, 0); Def.PutInteger(d, 0); Def.PutInteger(d, 0)
  END PutImageInfo;

  PROCEDURE PutDeviceEventsSupported(d: Def.Buffer);
    VAR w: INTEGER;
  BEGIN
    O.BeginArray(d, w);
    Def.PutHalfword(d, O.EVENT_OBJECTADDED);
    Def.PutHalfword(d, O.EVENT_OBJECTREMOVED);
    Def.PutHalfword(d, O.EVENT_OBJECTINFOCHANGED);
    O.EndArray(d, w, SYSTEM.SIZE(HALFWORD))
  END PutDeviceEventsSupported;

  PROCEDURE PutDevicePropsSupported(d: Def.Buffer);
    VAR w: INTEGER;
  BEGIN
    O.BeginArray(d, w);
    Def.PutHalfword(d, O.DEV_PROP_DEVICE_FRIENDLY_NAME);
    O.EndArray(d, w, SYSTEM.SIZE(HALFWORD))
  END PutDevicePropsSupported;

  PROCEDURE PutDeviceFormatsSupported(d: Def.Buffer);
    VAR w: INTEGER;
  BEGIN
    O.BeginArray(d, w);
    Def.PutHalfword(d, O.OBJ_FORMAT_UNDEFINED);
(*
    Def.PutHalfword(d, O.OBJ_FORMAT_EXECUTABLE);
    Def.PutHalfword(d, O.OBJ_FORMAT_TEXT);
    Def.PutHalfword(d, O.OBJ_FORMAT_BMP);
*)
    O.EndArray(d, w, SYSTEM.SIZE(HALFWORD))
  END PutDeviceFormatsSupported;

  PROCEDURE PutManufacturer(d: Def.Buffer);
  BEGIN O.Put1bString(d, "Christian Schoffit")
  END PutManufacturer;

  PROCEDURE PutModel(d: Def.Buffer);
  BEGIN O.Put1bString(d, "Oberon Station STM32F4")
  END PutModel;

  PROCEDURE PutDeviceVersion(d: Def.Buffer);
  BEGIN O.Put1bString(d, "1.0")
  END PutDeviceVersion;

  PROCEDURE PutSerialNumber(d: Def.Buffer);
    VAR t: INTEGER;
  BEGIN Def.PutByte(d, 33); (*must be excatly 32 hexadecimal characters for legacy compatibility reasons*)
    O.PutHexInteger(d, 0);
    SYSTEM.GET(BSP.UID_BASE + 8, t); O.PutHexInteger(d, t);
    SYSTEM.GET(BSP.UID_BASE + 4, t); O.PutHexInteger(d, t);
    SYSTEM.GET(BSP.UID_BASE, t); O.PutHexInteger(d, t);
    Def.PutHalfword(d, 0); (*string null terminator*)
  END PutSerialNumber;

  PROCEDURE PutStorageIDs(d: Def.Buffer);
  BEGIN Def.PutInteger(d, 1); (*one storage: the Oberon filesystem*)
    Def.PutInteger(d, STORAGE_ID); (*physical storage 1, logical storage 1*)
  END PutStorageIDs;

  PROCEDURE PutStorageType(d: Def.Buffer);
  BEGIN Def.PutHalfword(d, O.STORAGE_FIXED_RAM)
  END PutStorageType;

  PROCEDURE PutFilesystemType(d: Def.Buffer);
  BEGIN Def.PutHalfword(d, O.FILESYSTEM_GENERIC_FLAT)
  END PutFilesystemType;

  PROCEDURE PutAccessCapability(d: Def.Buffer);
  BEGIN Def.PutHalfword(d, O.ACCESS_CAP_RW)
  END PutAccessCapability;

  PROCEDURE PutMaxCapacity(d: Def.Buffer);
  BEGIN Def.PutInteger(d, MAX_CAPACITY); Def.PutInteger(d, 0)
  END PutMaxCapacity;

  PROCEDURE FreeSpaceInBytes(): INTEGER;
    RETURN (MAX_SECTORS - Files.fshd.NofSectors)*FileSystem.SectorSize
  END FreeSpaceInBytes;

  PROCEDURE PutFreeSpaceInBytes(d: Def.Buffer);
  BEGIN Def.PutInteger(d, FreeSpaceInBytes()); Def.PutInteger(d, 0)
  END PutFreeSpaceInBytes;

  PROCEDURE PutFreeSpaceInObjects(d: Def.Buffer);
  BEGIN Def.PutInteger(d, 0FFFFFFFFH)
  END PutFreeSpaceInObjects;

  PROCEDURE PutStorageDescription(d: Def.Buffer);
  BEGIN O.Put1bString(d, "Oberon Station")
  END PutStorageDescription;

  PROCEDURE PutVolumeIdentifier(d: Def.Buffer);
  BEGIN O.Put1bString(d, "OFS2 at block 100000H")
  END PutVolumeIdentifier;

  PROCEDURE PutObjectPropsSupported(d: Def.Buffer; ofc: INTEGER);
    VAR w: INTEGER;
  BEGIN
    O.BeginArray(d, w);
    Def.PutHalfword(d, O.OB_PROP_STORAGE_ID); Def.PutHalfword(d, O.OB_PROP_OBJECT_FORMAT);
    Def.PutHalfword(d, O.OB_PROP_OBJECT_SIZE); Def.PutHalfword(d, O.OB_PROP_OBJ_FILE_NAME);
    Def.PutHalfword(d, O.OB_PROP_DATE_MODIFIED);
(*
    IF ofc = O.OBJ_FORMAT_BMP THEN
      Def.PutHalfword(d, O.OB_PROP_WIDTH); Def.PutHalfword(d, O.OB_PROP_HEIGHT);
      Def.PutHalfword(d, O.OB_PROP_IMAGE_BIT_DEPTH);
    END;
*)
    O.EndArray(d, w, SYSTEM.SIZE(HALFWORD))
  END PutObjectPropsSupported;

  PROCEDURE PutObjectPropDefValue(d: Def.Buffer; opc, of, dt: INTEGER);
  BEGIN
    IF opc = O.OB_PROP_OBJ_FILE_NAME THEN O.Put1bString(d, "NewFile")
    ELSE
      IF dt = O.DATATYPE_UINT16 THEN Def.PutHalfword(d, 0)
      ELSIF dt = O.DATATYPE_UINT32 THEN Def.PutInteger(d, 0)
      ELSIF dt = O.DATATYPE_UINT64 THEN Def.PutInteger(d, 0); Def.PutInteger(d, 0) (*64bits*)
      ELSIF dt = O.DATATYPE_UINT128 THEN
        Def.PutInteger(d, 0); Def.PutInteger(d, 0); Def.PutInteger(d, 0); Def.PutInteger(d, 0) (*128bits*)
      ELSIF dt = O.DATATYPE_STR THEN Def.PutByte(d, 0)
      ELSE
        Log.Error("PutObjectPropDefValue opc: "); Log.ErrorHexVLen(opc, 4, FALSE);
        Log.ErrorString(", of: "); Log.ErrorHexVLen(of, 4, FALSE);
        Log.ErrorString(", dt: "); Log.ErrorHexVLen(dt, 4, FALSE);
        Log.ErrorString(" not handled"); Log.ErrorLn; Log.Flush
      END
    END
  END PutObjectPropDefValue;

  PROCEDURE PutObjectPropGroupCode(d: Def.Buffer; opc, of, dt: INTEGER);
  BEGIN 
    IF (opc = O.OB_PROP_STORAGE_ID) OR (opc = O.OB_PROP_OBJECT_FORMAT) OR
      (opc = O.OB_PROP_OBJ_FILE_NAME) OR (opc = O.OB_PROP_DATE_MODIFIED) OR
      (opc = O.OB_PROP_OBJECT_SIZE) THEN Def.PutInteger(d, GROUP_FILE)
    ELSE Def.PutInteger(d, GROUP_NONE)
    END
  END PutObjectPropGroupCode;

  PROCEDURE PutObjectPropFormFlag(d: Def.Buffer; opc, of, dt: INTEGER);
  BEGIN
    IF opc = O.OB_PROP_OBJECT_SIZE THEN Def.PutByte(d, O.FORM_RANGE); (*range form*)
      Def.PutInteger(d, 0); Def.PutInteger(d, 0); (*minimum value = 0*)
      Def.PutInteger(d, 3210912); Def.PutInteger(d, 0); (*maximum value = 3210912*)
      Def.PutInteger(d, 1); Def.PutInteger(d, 0); (*step size = 1*)
    ELSIF opc = O.OB_PROP_WIDTH THEN Def.PutByte(d, O.FORM_RANGE); (*range form*)
      Def.PutInteger(d, 0); (*minimum value*); Def.PutInteger(d, 1366); (*maximum value*)
      Def.PutInteger(d, 1); (*step size = 1*)
    ELSIF opc = O.OB_PROP_HEIGHT THEN Def.PutByte(d, O.FORM_RANGE); (*range form*)
      Def.PutInteger(d, 0); (*minimum value*); Def.PutInteger(d, 768); (*maximum value*)
      Def.PutInteger(d, 1); (*step size = 1*)
    ELSIF opc = O.OB_PROP_IMAGE_BIT_DEPTH THEN Def.PutByte(d, O.FORM_RANGE); (*range form*)
      Def.PutInteger(d, 8); (*minimum value*); Def.PutInteger(d, 8); (*maximum value*)
      Def.PutInteger(d, 1); (*step size = 1*)
    ELSIF opc = O.OB_PROP_OBJ_FILE_NAME THEN Def.PutByte(d, O.FORM_REGULAR_EXPRESSION);
      O.Put1bString(d, "[a-zA-Z][_0-9a-zA-Z\.]{0,29}")
    ELSIF opc = O.OB_PROP_DATE_MODIFIED THEN Def.PutByte(d, O.FORM_DATETIME);
    ELSE Def.PutByte(d, O.FORM_NONE)
    END
  END PutObjectPropFormFlag;

  PROCEDURE PutObjectPropGetSet(d: Def.Buffer; opc, of, dt: INTEGER);
  BEGIN
    IF opc = O.OB_PROP_OBJ_FILE_NAME THEN Def.PutByte(d, O.PROP_GET_SET)
    ELSE Def.PutByte(d, O.PROP_GET)
    END
  END PutObjectPropGetSet;

  PROCEDURE PutDeviceFriendlyName(d: Def.Buffer);
  BEGIN O.Put1bString(d, "The fabulous Oberon Station powered by the STM32F429I-DISCx board")
  END PutDeviceFriendlyName;

  PROCEDURE PutDevicePropValue(d: Def.Buffer; dpc: INTEGER);
  BEGIN
    IF dpc = O.DEV_PROP_DEVICE_FRIENDLY_NAME THEN PutDeviceFriendlyName(d)
    ELSE Def.PutByte(d, 0);
      Log.Error("PutDevicePropValue dpc: "); Log.ErrorHexVLen(dpc, 8, FALSE);
      Log.ErrorString(" not handled"); Log.ErrorLn; Log.Flush
    END
  END PutDevicePropValue;

  PROCEDURE getNext(VAR adr: INTEGER): BOOLEAN;
    VAR cont: BOOLEAN;
  BEGIN
    IF lohl = NIL THEN cont := FALSE
    ELSE IF idx = lohl.nofh THEN
        lohl := lohl.next; idx := 0
      END;
      IF lohl = NIL THEN cont := FALSE
      ELSE cont := TRUE; adr := lohl.handles[idx]; INC(idx)
      END
    END
    RETURN cont
  END getNext;

  PROCEDURE PutNextOHData(dev: Def.Handle; d: Def.Buffer);
    VAR adr: INTEGER; addvalid: BOOLEAN;
  BEGIN M.SwitchBuffer(d);
    REPEAT addvalid :=  getNext(adr); IF addvalid THEN Def.PutInteger(d, adr) END;
    UNTIL M.Overflow(d) OR ~addvalid; (*the buffer is now filled with wlen bytes*)
    M.PrepareBuffer(dev, d); (*prepare the buffer for next send*)
    IF d.length = 0 THEN (*this is the last call*)
      M.ExitCircularMode(dev, d); fops(O.UserIf).PutNextData := PutNextDataNone
    END
  END PutNextOHData;

  PROCEDURE storeFileHandle(name: FileDir.FileName; adr, date, size: INTEGER; VAR cont: BOOLEAN);
  BEGIN
    IF lohl.nofh = LEN(lohl.handles) THEN (*current array is full, allocate a new one*)
      NEW(lohl.next); lohl := lohl.next
    END;
    lohl.handles[lohl.nofh] := adr; INC(lohl.nofh)
  END storeFileHandle;

  PROCEDURE PutObjectHandles(dev: Def.Handle; d: Def.Buffer; sid, ofc, ofh: INTEGER): HALFWORD;
    VAR ret: HALFWORD; nbf: INTEGER;
  BEGIN ret := O.RESPONSE_OK;
    IF (sid # 00010001H) & (sid # 0FFFFFFFFH) THEN ret := O.RESPONSE_STORE_NOT_AVAILABLE
    ELSIF (ofh # 0) & (ofh # 0FFFFFFFFH) THEN ret := O.RESPONSE_INVALID_OBJECT_HANDLE
    ELSIF ofc # 0 THEN ret := O.RESPONSE_SPECIFICATION_BY_FORMAT_NOT_SUPPORTED
    ELSE NEW(ohl); lohl := ohl;
      FileDir.Enumerate(Files.fshd, "", storeFileHandle); (*enumerate all files addresses and store them in ohl*)
      lohl := ohl; nbf := 0; REPEAT INC(nbf, lohl.nofh); lohl := lohl.next UNTIL lohl = NIL;
      O.UpdateContainerLength(d, O.CONT_HEADER_SIZE + (nbf+1)*4); (*fix container size*)
      Def.PutInteger(d, nbf); (*array len*)
      lohl := ohl; idx := 0; M.EnterCircularMode(dev, d);
      fops(O.UserIf).PutNextData := PutNextOHData; PutNextOHData(dev, d)
    END
    RETURN ret
  END PutObjectHandles;

  PROCEDURE GetNumObjects(sid, ofc, oha: INTEGER; VAR nb: INTEGER): HALFWORD;
    VAR ret: HALFWORD;
  BEGIN ret := O.RESPONSE_OK;
    IF (sid # 00010001H) & (sid # 0FFFFFFFFH) THEN ret := O.RESPONSE_STORE_NOT_AVAILABLE
    ELSIF ofc # 0 THEN ret := O.RESPONSE_SPECIFICATION_BY_FORMAT_NOT_SUPPORTED
    ELSIF oha # 0 THEN ret := O.RESPONSE_PARAMETER_NOT_SUPPORTED
    ELSE
      IF ohl = NIL THEN NEW(ohl); lohl := ohl; FileDir.Enumerate(Files.fshd, "", storeFileHandle) END;
      lohl := ohl; nb := 0; REPEAT INC(nb, lohl.nofh); lohl := lohl.next UNTIL lohl = NIL;
    END
    RETURN ret
  END GetNumObjects;

  PROCEDURE NewFile(name: ARRAY OF CHAR): Files.File;
  BEGIN FW := Files.New(name)
    RETURN FW
  END  NewFile;

  PROCEDURE ReceiveObjectInfoData(d: Def.Buffer; tid: INTEGER; VAR rsp: O.ParamContainer);
    VAR ocs: INTEGER; fn: FileDir.FileName; fh: FileDir.FileHeader;
  BEGIN
(*
    Log.Debug("object info container, length: "); Log.DebugInt(d.length, 1);
    Log.DebugString(", size: "); Log.DebugInt(d.size, 1);
    Log.DebugLn;
*)
    IF rsp.code = O.RESPONSE_OK THEN ASSERT(d.length < d.size); (*expect that object info fits in one packet*)
      d.index := 4;
      IF Def.GetHalfword(d) # O.CONT_TYPE_DATA THEN rsp.code := O.RESPONSE_INVALID_DATASET
      ELSIF Def.GetHalfword(d) # O.OP_SEND_OBJECT_INFO THEN rsp.code := O.RESPONSE_INVALID_DATASET
      ELSIF Def.GetInteger(d) # tid THEN rsp.code := O.RESPONSE_INVALID_TRANSACTION_ID
      ELSE d.index := O.CONT_HEADER_SIZE + 8; (*go to object compressed size*) 
        ocs := Def.GetInteger(d); d.index := O.CONT_HEADER_SIZE + 52; (*go to filename*)
        IF (ocs < 0) OR (ocs > FreeSpaceInBytes()) THEN rsp.code := O.RESPONSE_STORE_FULL
        ELSIF ~O.GetString(d, fn) OR (NewFile(fn) = NIL) THEN rsp.code := O.RESPONSE_INVALID_PARAMETER
        ELSE (*We have successfully created a new file*)
          rsp.Params[0] := STORAGE_ID; rsp.Params[1] := 0; Files.Close(FW); (*create file header page on SD Card*)
          rsp.Params[2] := Files.Adr(FW); INC(rsp.CLen, 12)
(*
          Log.Debug("object info container, CLen: ");  Log.DebugInt(rsp.CLen , 1);
          Log.DebugString(", Param1: "); Log.DebugHexVLen(rsp.Params[0] , 8, FALSE);
          Log.DebugString(", Param2: "); Log.DebugInt(rsp.Params[1] , 1);
          Log.DebugString(", Param3: "); Log.DebugInt(rsp.Params[2] , 1);
          Log.DebugLn
*)
        END
      END
    END;
    fops(O.UserIf).ReceiveNextData := ReceiveNextDataUndefined (*no more data*)
  END ReceiveObjectInfoData;

  PROCEDURE ProcessSendObjectInfoCommand(sid, poh: INTEGER): HALFWORD;
    VAR ret: HALFWORD;
  BEGIN ret := O.RESPONSE_OK;
(*    Log.Debug("SendObjectInfo, poh: "); Log.DebugInt(poh, 1); Log.DebugLn;*)
    IF (sid # 0) & (sid # STORAGE_ID) THEN ret := O.RESPONSE_STORE_NOT_AVAILABLE
    ELSIF (poh # 0) & (poh # 0FFFFFFFFH) THEN ret := O.RESPONSE_SPECIFICATION_OF_DESTINATION_UNSUPPORTED
    END;
    fops(O.UserIf).ReceiveNextData := ReceiveObjectInfoData
    RETURN ret
  END ProcessSendObjectInfoCommand;

  PROCEDURE ReceiveObjectDataNext(d: Def.Buffer; tid: INTEGER; VAR rsp: O.ParamContainer);
    VAR l: INTEGER;
  BEGIN (*any packets but first*)
    IF rsp.code = O.RESPONSE_OK THEN
      l := d.length; d.index := 0;
      WHILE l >= 4 DO Files.WriteInt(RW, Def.GetInteger(d)); DEC(l, 4) END;
      WHILE l > 0 DO Files.WriteByte(RW, Def.GetByte(d)); DEC(l) END;
      IF d.length < d.size THEN (*this is the last packet*) Files.Register(FW) END
    END;
    IF d.length < d.size THEN  fops(O.UserIf).ReceiveNextData := ReceiveNextDataUndefined END
  END ReceiveObjectDataNext;

  PROCEDURE ReceiveObjectDataFirst(d: Def.Buffer; tid: INTEGER; VAR rsp: O.ParamContainer);
    VAR l: INTEGER;
  BEGIN (*first packet of the container*)
    IF rsp.code = O.RESPONSE_OK THEN
      d.index := 4;
      IF Def.GetHalfword(d) # O.CONT_TYPE_DATA THEN rsp.code := O.RESPONSE_INVALID_DATASET
      ELSIF Def.GetHalfword(d) # O.OP_SEND_OBJECT THEN rsp.code := O.RESPONSE_INVALID_DATASET
      ELSIF Def.GetInteger(d) # tid THEN rsp.code := O.RESPONSE_INVALID_TRANSACTION_ID
      ELSE (*container is valid*) l := d.length - O.CONT_HEADER_SIZE; Files.Set(RW, FW, 0);
        WHILE l >= 4 DO Files.WriteInt(RW, Def.GetInteger(d)); DEC(l, 4) END;
        WHILE l > 0 DO Files.WriteByte(RW, Def.GetByte(d)); DEC(l) END;
      END
    END;
    IF d.length < d.size THEN (*this is the last packet*) Files.Register(FW);
      fops(O.UserIf).ReceiveNextData := ReceiveNextDataUndefined
    ELSE fops(O.UserIf).ReceiveNextData := ReceiveObjectDataNext
    END
  END ReceiveObjectDataFirst;

  PROCEDURE ProcessSendObjectCommand(): HALFWORD;
    VAR ret: HALFWORD;
  BEGIN ret := O.RESPONSE_OK;
    IF FW = NIL THEN ret := O.RESPONSE_NO_VALID_OBJECT_INFO END;
    fops(O.UserIf).ReceiveNextData := ReceiveObjectDataFirst;
    RETURN ret
  END ProcessSendObjectCommand;

  PROCEDURE GetFileHeader(oh: INTEGER; VAR fh: FileDir.FileHeader): HALFWORD;
    VAR ret: HALFWORD;
  BEGIN ret := O.RESPONSE_OK;
    IF oh DIV 29*29 # oh THEN ret := O.RESPONSE_INVALID_OBJECT_HANDLE
    ELSE FileSystem.GetSector(Files.fshd, oh, fh);
      IF fh.mark # FileDir.HeaderMark THEN ret := O.RESPONSE_INVALID_OBJECT_HANDLE END
    END
    RETURN ret
  END GetFileHeader;

  PROCEDURE DeleteObject(oh, ofc: INTEGER): HALFWORD;
    VAR ret: HALFWORD; fh: FileDir.FileHeader; ext: FileDir.FileName;
      res: INTEGER;
  BEGIN
    IF (oh = 0) OR (oh = 0FFFFFFFFH) THEN ret := O.RESPONSE_PARAMETER_NOT_SUPPORTED
    ELSIF ofc # 0 THEN ret := O.RESPONSE_SPECIFICATION_BY_FORMAT_NOT_SUPPORTED
    ELSE ret := GetFileHeader(oh, fh);
      IF ret = O.RESPONSE_OK THEN GetExt(fh.name, ext);
        IF (ext = "Mod") OR (ext = "m4c") THEN ret := O.RESPONSE_OBJECT_WRITEPROTECTED
        ELSE Files.Delete(fh.name, res);
          IF res # 0 THEN ret := O.RESPONSE_INVALID_OBJECT_HANDLE END
        END
      END
    END
    RETURN ret
  END DeleteObject;

  PROCEDURE ReceiveObjectPropValueData(d: Def.Buffer; tid: INTEGER; VAR rsp: O.ParamContainer);
    VAR nfn: FileDir.FileName; res: INTEGER;
  BEGIN
    Log.Debug("object info container, length: "); Log.DebugInt(d.length, 1);
    Log.DebugString(", size: "); Log.DebugInt(d.size, 1);
    Log.DebugLn;
    IF rsp.code = O.RESPONSE_OK THEN ASSERT(d.length < d.size); (*expect that object info fits in one packet*)
      d.index := 4;
      IF Def.GetHalfword(d) # O.CONT_TYPE_DATA THEN rsp.code := O.RESPONSE_INVALID_DATASET
      ELSIF Def.GetHalfword(d) # O.OP_SET_OBJECT_PROP_VALUE THEN rsp.code := O.RESPONSE_INVALID_DATASET
      ELSIF Def.GetInteger(d) # tid THEN rsp.code := O.RESPONSE_INVALID_TRANSACTION_ID
      ELSIF ~O.GetString(d, nfn) THEN rsp.code := O.RESPONSE_INVALID_OBJECT_PROP_VALUE
      ELSE Files.Rename(fn, nfn, res); fn := "";
        IF res # 0 THEN rsp.code := O.RESPONSE_ACCESS_DENIED END
      END
    END;
    Log.Debug("response code: "); Log.DebugHexVLen(rsp.code, 4, FALSE); Log.DebugLn;
    fops(O.UserIf).ReceiveNextData := ReceiveNextDataUndefined (*no more data*)
  END ReceiveObjectPropValueData;

  PROCEDURE ProcessSetObjectPropValueCommand(oh, opc: INTEGER): HALFWORD;
    VAR ret: HALFWORD; fh: FileDir.FileHeader;
  BEGIN ret := O.RESPONSE_OK;
    Log.Debug("SetObjectPropValue, oh: "); Log.DebugInt(oh, 1); Log.DebugLn;
    Log.Debug("opc: "); Log.DebugHexVLen(opc, 4, FALSE); Log.DebugLn;
    IF opc # O.OB_PROP_OBJ_FILE_NAME THEN ret := O.RESPONSE_INVALID_OBJECT_PROP_CODE
    ELSE ret := GetFileHeader(oh, fh)
    END;
    IF ret = O.RESPONSE_OK THEN fn := fh.name; Log.Debug("fn: "); Log.DebugString(fn); Log.DebugLn END;
    fops(O.UserIf).ReceiveNextData := ReceiveObjectPropValueData
    RETURN ret
  END ProcessSetObjectPropValueCommand;

  PROCEDURE PutObjectStorageId(d: Def.Buffer; oh: INTEGER);
  BEGIN Def.PutInteger(d, STORAGE_ID)
  END PutObjectStorageId;

  PROCEDURE PutObjectFormat(d: Def.Buffer; oh: INTEGER);
  BEGIN Def.PutHalfword(d, O.OBJ_FORMAT_UNDEFINED)
  END PutObjectFormat;

  PROCEDURE FileSize(fh: FileDir.FileHeader): INTEGER;
    RETURN fh.aleng*FileDir.SectorSize + fh.bleng - FileDir.HeaderSize
  END FileSize;

  PROCEDURE GetFileInfo(oh: INTEGER; VAR fn, dm: O.String; VAR cs: INTEGER): HALFWORD;
    VAR ret: HALFWORD; fh: FileDir.FileHeader; iso: ARRAY 16 OF CHAR;
  BEGIN ret := GetFileHeader(oh, fh);
    IF ret = O.RESPONSE_OK THEN O.StringToUnicode(fh.name, fn);
      DateToString(fh.date, iso); O.StringToUnicode(iso, dm);
      cs := FileSize(fh)
    END
    RETURN ret
  END GetFileInfo;

  PROCEDURE PutThumbFormat(d: Def.Buffer; oh: INTEGER);
  BEGIN Def.PutHalfword(d, O.OBJ_FORMAT_UNDEFINED)
  END PutThumbFormat;

  PROCEDURE PutFilePropListFirst3Elts(d: Def.Buffer; oh: INTEGER; opc: HALFWORD);
  BEGIN INC(count);
    Def.PutInteger(d, oh); Def.PutHalfword(d, opc);
    Def.PutHalfword(d, O.Get_ObjectPropDatatype(opc))
  END PutFilePropListFirst3Elts;

  PROCEDURE PutOPL(d: Def.Buffer; adr: INTEGER): HALFWORD;
    VAR ret: HALFWORD; iso: ARRAY 16 OF CHAR;  fh: FileDir.FileHeader;
  BEGIN ret := GetFileHeader(adr, fh);
    IF ret = O.RESPONSE_OK THEN
      IF oPc = 0FFFFFFFFH THEN (*all properties except those with group code = 0FFFFFFFFH*)
        PutFilePropListFirst3Elts(d, adr, O.OB_PROP_STORAGE_ID); Def.PutInteger(d, STORAGE_ID);
        PutFilePropListFirst3Elts(d, adr, O.OB_PROP_OBJECT_FORMAT); Def.PutHalfword(d, O.OBJ_FORMAT_UNDEFINED);
        PutFilePropListFirst3Elts(d, adr, O.OB_PROP_OBJECT_SIZE); Def.PutInteger(d, FileSize(fh)); Def.PutInteger(d, 0);
        PutFilePropListFirst3Elts(d, adr, O.OB_PROP_OBJ_FILE_NAME); O.Put1bString(d, fh.name);
        PutFilePropListFirst3Elts(d, adr, O.OB_PROP_DATE_MODIFIED); DateToString(fh.date, iso); O.Put1bString(d, iso)
      ELSIF oPc = 0 THEN (*filter properties by group code*)
        IF opGc = GROUP_FILE THEN (*file group*)
          PutFilePropListFirst3Elts(d, adr, O.OB_PROP_STORAGE_ID); Def.PutInteger(d, STORAGE_ID);
          PutFilePropListFirst3Elts(d, adr, O.OB_PROP_OBJECT_FORMAT); Def.PutHalfword(d, O.OBJ_FORMAT_UNDEFINED);
          PutFilePropListFirst3Elts(d, adr, O.OB_PROP_OBJECT_SIZE); Def.PutInteger(d, FileSize(fh)); Def.PutInteger(d, 0);
          PutFilePropListFirst3Elts(d, adr, O.OB_PROP_OBJ_FILE_NAME); O.Put1bString(d, fh.name);
          PutFilePropListFirst3Elts(d, adr, O.OB_PROP_DATE_MODIFIED); DateToString(fh.date, iso); O.Put1bString(d, iso)
        END
      ELSIF oPc = O.OB_PROP_STORAGE_ID THEN PutFilePropListFirst3Elts(d, adr, O.OB_PROP_STORAGE_ID);
        Def.PutInteger(d, STORAGE_ID)
      ELSIF oPc = O.OB_PROP_OBJECT_FORMAT THEN PutFilePropListFirst3Elts(d, adr, O.OB_PROP_OBJECT_FORMAT);
        Def.PutHalfword(d, O.OBJ_FORMAT_UNDEFINED)
      ELSIF oPc = O.OB_PROP_OBJECT_SIZE THEN PutFilePropListFirst3Elts(d, adr, O.OB_PROP_OBJECT_SIZE);
        Def.PutInteger(d, FileSize(fh)); Def.PutInteger(d, 0)
      ELSIF oPc = O.OB_PROP_OBJ_FILE_NAME THEN PutFilePropListFirst3Elts(d, adr, O.OB_PROP_OBJ_FILE_NAME);
        O.Put1bString(d, fh.name)
      ELSIF oPc = O.OB_PROP_DATE_MODIFIED THEN PutFilePropListFirst3Elts(d, adr, O.OB_PROP_DATE_MODIFIED);
        DateToString(fh.date, iso); O.Put1bString(d, iso)
      END
    END
    RETURN ret
  END PutOPL;

  PROCEDURE PutNextPLData(dev: Def.Handle; d: Def.Buffer);
    VAR ret: HALFWORD; adr, len: INTEGER; addvalid: BOOLEAN;
  BEGIN M.SwitchBuffer(d);
    REPEAT addvalid :=  getNext(adr);
      IF addvalid THEN ret := PutOPL(d, adr);
        IF nbo # 0 THEN (*fix array size*) len := d.length; d.length := O.CONT_HEADER_SIZE;
          Def.PutInteger(d, nbo*count); d.length := len; nbo := 0
        END
      END
    UNTIL M.Overflow(d) OR ~addvalid; (*the buffer is now filled with wlen bytes*)
    M.PrepareBuffer(dev, d); (*prepare the buffer for next send*)
    IF d.length = 0 THEN (*this is the last call*)
      M.ExitCircularMode(dev, d); fops(O.UserIf).PutNextData := PutNextDataNone
    END
  END PutNextPLData;

  PROCEDURE PutObjectPropList(dev: Def.Handle; d: Def.Buffer; oh, ofc, opc, opgc, depth: INTEGER): HALFWORD;
    VAR ret: HALFWORD; len, lenpos, nbf: INTEGER;
  BEGIN ret := O.RESPONSE_OK; lenpos := d.length; count := 0; Def.PutInteger(d, 0); (*placeholder*)
    IF (opc = 0) & (opgc = 0) THEN ret := O.RESPONSE_PARAMETER_NOT_SUPPORTED
    ELSIF ofc # 0 THEN ret := O.RESPONSE_SPECIFICATION_BY_FORMAT_NOT_SUPPORTED
    ELSIF (oh = 0) & (depth = 0) THEN Def.PutInteger(d, 0) (*return empty set*)
    ELSE oPc := opc; opGc := opgc;
      IF (oh = 0) OR (oh = 0FFFFFFFFH) THEN
        O.UpdateContainerLength(d, 0FFFFFFFFH); (*the container size is unknown until the process is complete*)
        IF ohl = NIL THEN NEW(ohl); lohl := ohl; FileDir.Enumerate(Files.fshd, "", storeFileHandle) END;
        nbf := 0; lohl := ohl; REPEAT INC(nbf, lohl.nofh); lohl := lohl.next UNTIL lohl = NIL; (*count files*)
        nbo := nbf; (*working information used by PutNextPLData to compute actual length of the array*)
        lohl := ohl; idx := 0; M.EnterCircularMode(dev, d);
        fops(O.UserIf).PutNextData := PutNextPLData; PutNextPLData(dev, d)
      ELSE ret := PutOPL(d, oh);
        len := d.length; d.length := lenpos; Def.PutInteger(d, count); d.length := len
      END; d := NIL
    END
    RETURN ret
  END PutObjectPropList;

  PROCEDURE PutNextObjectData(dev: Def.Handle; d: Def.Buffer);
    VAR b: BYTE;
  BEGIN M.SwitchBuffer(d);
    REPEAT Files.ReadByte(RR, b); IF ~RR.eof THEN Def.PutByte(d, b) END
    UNTIL M.Overflow(d) OR RR.eof; (*the buffer is now filled with wlen bytes*)
    M.PrepareBuffer(dev, d); (*prepare the buffer for next send*)
(*    Log.Debug("length: "); Log.DebugInt(d.length, 1); Log.DebugLn;*)
    IF d.length = 0 THEN (*this is the last call*)
      M.ExitCircularMode(dev, d); fops(O.UserIf).PutNextData := PutNextDataNone
    END
  END PutNextObjectData;

  PROCEDURE PutObject(dev: Def.Handle; d: Def.Buffer; oh: INTEGER): HALFWORD;
    VAR ret: HALFWORD;
  BEGIN ret := O.RESPONSE_OK; FR := Files.OldByAdr(oh);
    IF FR = NIL THEN ret := O.RESPONSE_INVALID_OBJECT_HANDLE
    ELSE O.UpdateContainerLength(d, O.CONT_HEADER_SIZE + Files.Length(FR));
      Files.Set(RR, FR, 0); M.EnterCircularMode(dev, d);
      fops(O.UserIf).PutNextData := PutNextObjectData; PutNextObjectData(dev, d)
    END
    RETURN ret
  END PutObject;

  PROCEDURE PutObjectPropValue(d: Def.Buffer; oh, opc: INTEGER): HALFWORD;
    VAR ret: HALFWORD; fh: FileDir.FileHeader; ext: FileDir.FileName; date: ARRAY 16 OF CHAR;
  BEGIN
    IF opc = O.OB_PROP_STORAGE_ID THEN Def.PutInteger(d, STORAGE_ID)
    ELSIF opc = O.OB_PROP_OBJECT_FORMAT THEN Def.PutHalfword(d, O.OBJ_FORMAT_UNDEFINED)
    ELSE ret := GetFileHeader(oh, fh);
      IF ret = O.RESPONSE_OK THEN
        IF opc = O.OB_PROP_OBJECT_SIZE THEN Def.PutInteger(d, FileSize(fh)); Def.PutInteger(d, 0)
        ELSIF opc = O.OB_PROP_OBJ_FILE_NAME THEN O.Put1bString(d, fh.name)
        ELSIF opc = O.OB_PROP_DATE_MODIFIED THEN DateToString(fh.date, date); O.Put1bString(d, date)
        END
      END
    END
    RETURN ret
  END PutObjectPropValue;

  PROCEDURE initFops(): Def.UserData;
    VAR u!: O.UserIf;
  BEGIN NEW(u);
    u.Init := Init;
    u.DeInit := DeInit;
    u.CloseSession := CloseSession;
    u.EventReceived := EventReceived;
    u.GetNumObjects := GetNumObjects;
    u.ProcessSendObjectInfoCommand := ProcessSendObjectInfoCommand;
    u.ProcessSendObjectCommand := ProcessSendObjectCommand;
    u.DeleteObject := DeleteObject;
    u.ProcessSetObjectPropValueCommand := ProcessSetObjectPropValueCommand;
    u.Cancel := Cancel;
    u.PutVendorExtension := PutVendorExtension;
    u.PutDeviceOpsSupported := PutDeviceOpsSupported;
    u.PutDeviceEventsSupported := PutDeviceEventsSupported;
    u.PutDevicePropsSupported := PutDevicePropsSupported;
    u.PutDeviceCaptureFormatsSupported := PutDeviceFormatsSupported;
    u.PutDevicePlaybackFormatsSupported := PutDeviceFormatsSupported;
    u.PutManufacturer := PutManufacturer;
    u.PutModel := PutModel;
    u.PutDeviceVersion := PutDeviceVersion;
    u.PutSerialNumber := PutSerialNumber;
    u.PutStorageIDs := PutStorageIDs;
    u.PutStorageType := PutStorageType;
    u.PutFilesystemType := PutFilesystemType;
    u.PutAccessCapability := PutAccessCapability;
    u.PutMaxCapacity := PutMaxCapacity;
    u.PutFreeSpaceInBytes := PutFreeSpaceInBytes;
    u.PutFreeSpaceInObjects := PutFreeSpaceInObjects;
    u.PutStorageDescription := PutStorageDescription;
    u.PutVolumeIdentifier := PutVolumeIdentifier;
    u.PutObjectHandles := PutObjectHandles;
    u.PutObjectStorageId := PutObjectStorageId;
    u.PutObjectFormat := PutObjectFormat;
    u.PutProtectionStatus := Put0W1p;
    u.PutThumbFormat := PutThumbFormat;
    u.GetFileInfo := GetFileInfo;
    u.PutThumbCompressedSize := Put0I1p;
    u.PutThumbPixWidth := Put0I1p;
    u.PutThumbPixHeight := Put0I1p;
    u.PutImageInfo := PutImageInfo;
    u.PutParentObject := Put0I1p;
    u.PutAssociationType := Put0W1p;
    u.PutAssociationDesc := Put0I1p;
    u.PutSequenceNumber := Put0I1p;
    u.PutDateCreated := Put0S1p;
    u.PutKeywords := Put0S1p;
    u.PutObjectPropsSupported := PutObjectPropsSupported;
    u.PutObjectPropDefValue := PutObjectPropDefValue;
    u.PutObjectPropGroupCode := PutObjectPropGroupCode;
    u.PutObjectPropFormFlag := PutObjectPropFormFlag;
    u.PutObjectPropGetSet := PutObjectPropGetSet;
    u.PutObjectPropList := PutObjectPropList;
    u.PutObjectPropValue := PutObjectPropValue;
    u.PutObject := PutObject;
    u.PutDeviceFriendlyName := PutDeviceFriendlyName;
    u.PutDevicePropValue := PutDevicePropValue;
    u.PutNextData := PutNextDataNone;
    u.ReceiveNextData := ReceiveNextDataUndefined;

    RETURN u
  END initFops;

BEGIN fops := initFops(); Descriptors := USBDMTPDesc.Descriptors; CLASS := M.CLASS
END USBDMTPOberon.

OM4Tool.DecSym USBDMTPOberon.sm4
