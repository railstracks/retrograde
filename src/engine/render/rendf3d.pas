unit RendF3D;

{$MODE OBJFPC}

interface

uses
  Rend2D,
  S3DRas;

type
  TFill3DRenderer = class
  public
    procedure Draw(const R: IBasic2DRender; const Batch: TS3DTriBatch);
  end;

implementation

procedure TFill3DRenderer.Draw(const R: IBasic2DRender; const Batch: TS3DTriBatch);
begin
  if R = nil then
    Exit;
  if Batch.Count < 0 then
    Exit;
end;

end.
