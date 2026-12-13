program GalleryFMX;

{$DEFINE GALLERY_FMX}
{$I ..\shared\Gallery.inc}
{$R *.res}

var
  Gallery: TGallery;
begin
  Application.Initialize;
  if not ExportRequested then
  begin
    Application.CreateForm(TGallery, Gallery);
    Application.Run;
  end;
end.
