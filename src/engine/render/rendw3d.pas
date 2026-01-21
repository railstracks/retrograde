unit RendW3D;

{$MODE OBJFPC}

interface

uses
  Render,
  WireBat;

type
  TWire3DRenderer = class
  public
    procedure Draw(const R: IBasic2DRender; const Batch: TWireBatch);
  end;

implementation

procedure TWire3DRenderer.Draw(const R: IBasic2DRender; const Batch: TWireBatch);
var
  i: Integer;
  line: TWireLine;
begin
  for i := 0 to Batch.Count - 1 do
  begin
    line := Batch.Lines[i];
    R.Line(line.X1, line.Y1, line.X2, line.Y2, line.Color);
  end;
end;

end.
