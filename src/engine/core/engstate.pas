unit EngState;

{$MODE OBJFPC}

interface

type
  TStateKey = ShortString;

procedure StateInit;
procedure StateShutdown;
procedure StateClear;

procedure StateSetObject(const Key: TStateKey; Obj: TObject);
function StateGetObject(const Key: TStateKey): TObject;
function StateHas(const Key: TStateKey): Boolean;

procedure StateSetString(const Key: TStateKey; const Value: String);
function StateGetString(const Key: TStateKey; const Default: String): String;

implementation

uses
  SysUtils,
  Contnrs;

type
  TStateString = class(TObject)
  public
    Value: String;
    constructor Create(const AValue: String);
  end;

var
  StateList : TFPHashObjectList = nil;

constructor TStateString.Create(const AValue: String);
begin
  inherited Create;
  Value := AValue;
end;

procedure StateInit;
begin
  if Assigned(StateList) then
    Exit;

  StateList := TFPHashObjectList.Create(True);
end;

procedure StateShutdown;
begin
  FreeAndNil(StateList);
end;

procedure StateClear;
begin
  if Assigned(StateList) then
    StateList.Clear;
end;

procedure StateSetObject(const Key: TStateKey; Obj: TObject);
var
  idx : Integer;
begin
  if not Assigned(StateList) then
    StateInit;

  idx := StateList.FindIndexOf(Key);
  if idx >= 0 then
    StateList.Delete(idx);

  StateList.Add(Key, Obj);
end;

function StateGetObject(const Key: TStateKey): TObject;
begin
  if not Assigned(StateList) then
    Exit(nil);

  Result := StateList.Find(Key);
end;

function StateHas(const Key: TStateKey): Boolean;
begin
  Result := StateGetObject(Key) <> nil;
end;

procedure StateSetString(const Key: TStateKey; const Value: String);
begin
  StateSetObject(Key, TStateString.Create(Value));
end;

function StateGetString(const Key: TStateKey; const Default: String): String;
var
  Obj : TObject;
begin
  Obj := StateGetObject(Key);
  if Obj is TStateString then
    Result := TStateString(Obj).Value
  else
    Result := Default;
end;

end.
