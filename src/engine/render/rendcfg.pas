unit RendCfg;

{$MODE OBJFPC}

interface

uses
  Render;

type
  TBasic2DVideoMode = (
    vmAuto,
    vmSVGA,
    vmVGA,
    vmEGA,
    vmCGA
  );

procedure SetBasic2DSize(AWidth, AHeight: Integer);
function GetBasic2DSize: TSurfaceDesc;
procedure SetBasic2DVideoMode(Mode: TBasic2DVideoMode);
function GetBasic2DVideoMode: TBasic2DVideoMode;
procedure SetBasic2DVSyncEnabled(Enabled: Boolean);
function GetBasic2DVSyncEnabled: Boolean;

implementation

var
  Basic2DSize : TSurfaceDesc;
  Basic2DVideoMode : TBasic2DVideoMode;
  Basic2DVSyncEnabled : Boolean;

procedure SetBasic2DSize(AWidth, AHeight: Integer);
begin
  if AWidth > 0 then
    Basic2DSize.Width := AWidth;
  if AHeight > 0 then
    Basic2DSize.Height := AHeight;
end;

function GetBasic2DSize: TSurfaceDesc;
begin
  Result := Basic2DSize;
end;

procedure SetBasic2DVideoMode(Mode: TBasic2DVideoMode);
begin
  Basic2DVideoMode := Mode;
end;

function GetBasic2DVideoMode: TBasic2DVideoMode;
begin
  Result := Basic2DVideoMode;
end;

procedure SetBasic2DVSyncEnabled(Enabled: Boolean);
begin
  Basic2DVSyncEnabled := Enabled;
end;

function GetBasic2DVSyncEnabled: Boolean;
begin
  Result := Basic2DVSyncEnabled;
end;

initialization
  Basic2DSize.Width := 320;
  Basic2DSize.Height := 200;
  Basic2DVideoMode := vmAuto;
  Basic2DVSyncEnabled := True;

end.
