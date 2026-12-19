MODULE Out; (*C. Schoffit 06.10.24*)
  IMPORT Texts, Oberon;

  VAR  W: Texts.Writer;

  PROCEDURE String*(s: ARRAY OF CHAR);
  BEGIN Texts.WriteString(W, s); Texts.Append(Oberon.Log, W.buf)
  END String;

  PROCEDURE Int*(v: LONGINT; l: INTEGER);
  BEGIN Texts.WriteInt(W, v, l); Texts.Append(Oberon.Log, W.buf)
  END Int;

  PROCEDURE Real*(v: REAL; l: INTEGER);
  BEGIN Texts.WriteReal(W, v, l); Texts.Append(Oberon.Log, W.buf)
  END Real;

  PROCEDURE Ln*;
  BEGIN Texts.WriteLn(W); Texts.Append(Oberon.Log, W.buf)
  END Ln;

BEGIN Texts.OpenWriter(W)
END Out.
