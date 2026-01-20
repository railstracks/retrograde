unit BackAuto;

{$MODE OBJFPC}

interface

uses
  Render;

type
  TAutoBackend = class(TInterfacedObject, IRenderBackend)
  private
    FPrimary   : IRenderBackend;
    FSecondary : IRenderBackend;
    FActive    : IRenderBackend;
    FKey       : String;
    FValue     : String;
  public
    constructor Create(
      const Primary, Secondary: IRenderBackend;
      const ActiveKey, ActiveValue: String
    );

    procedure Init(const Desc: TSurfaceDesc);
    procedure Present;
    procedure Shutdown;
  end;

implementation

uses
  EngState;

constructor TAutoBackend.Create(
  const Primary, Secondary: IRenderBackend;
  const ActiveKey, ActiveValue: String
);
begin
  inherited Create;
  FPrimary := Primary;
  FSecondary := Secondary;
  FActive := nil;
  FKey := ActiveKey;
  FValue := ActiveValue;
end;

procedure TAutoBackend.Init(const Desc: TSurfaceDesc);
var
  stateVal : String;
begin
  { If already initialized, do nothing }
  if Assigned(FActive) then
    Exit;

  { Try primary backend first }
  if Assigned(FPrimary) then
  begin
    FPrimary.Init(Desc);
    stateVal := StateGetString(FKey, '');
    if stateVal = FValue then
    begin
      FActive := FPrimary;
      Exit;
    end;

    FPrimary.Shutdown;
  end;

  { Fall back to secondary }
  if Assigned(FSecondary) then
  begin
    FSecondary.Init(Desc);
    FActive := FSecondary;
  end;
end;

procedure TAutoBackend.Present;
begin
  if Assigned(FActive) then
    FActive.Present;
end;

procedure TAutoBackend.Shutdown;
begin
  if Assigned(FActive) then
    FActive.Shutdown;
  FActive := nil;
end;

end.
