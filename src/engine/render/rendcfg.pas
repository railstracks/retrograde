unit RendCfg;

{$MODE OBJFPC}

interface

uses
  Render;

procedure SetBasic2DSize(AWidth, AHeight: Integer);
function GetBasic2DSize: TSurfaceDesc;

implementation

var
  Basic2DSize : TSurfaceDesc;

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

initialization
  Basic2DSize.Width := 320;
  Basic2DSize.Height := 200;

end.
