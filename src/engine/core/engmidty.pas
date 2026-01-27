unit EngMidTy;

{$MODE OBJFPC}
{$H+}

interface

type
  PMidiOutEvent = ^TMidiOutEvent;
  TMidiOutEvent = packed record
    TimeUs : QWord;
    Status : Byte;
    Data1  : Byte;
    Data2  : Byte;
    DataLen: Byte;
  end;

  TMidiSong = class
  public
    FEvents    : PMidiOutEvent;
    FEventCount: Integer;
    FDataBytes : LongInt;
    destructor Destroy; override;
  end;

implementation

destructor TMidiSong.Destroy;
begin
  if FEvents <> nil then
    FreeMem(FEvents);
  FEvents := nil;
  FEventCount := 0;
  FDataBytes := 0;
  inherited Destroy;
end;

end.
