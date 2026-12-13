unit GallerySupport;

{ Non-visual parts of the Delphi examples. The catalogue and the Pascal
  equivalents of the ECharts page callbacks are shared with Lazarus. }
interface

uses
  System.SysUtils, System.Classes, ugalleryindex;

function FindGallery: string;
function ReadGalleryOption(const Folder, FileName: string): string;
function GalleryImageFile(const Folder, Url: string): string;
function PrepareOption(const Entry: TGalleryEntry; const Text, Maps: string): string;
function GalleryNotes(const Entry: TGalleryEntry; const Text, Maps, Images: string;
  Shortened: Boolean; out Notice: string): string;

implementation

uses
  System.IOUtils, System.StrUtils, tyControls.AdvanceChart.Diagnose,
  ugenerated, umaps, ucallbacks;

function FindGallery: string;
var
  Dir, Found: string;
  function Probe(const Candidate: string): Boolean;
  begin
    Found := IncludeTrailingPathDelimiter(Candidate);
    Result := FileExists(Found + 'index.json');
  end;
begin
  if (ParamCount > 0) and not StartsStr('--', ParamStr(1)) then
  begin
    Dir := ExpandFileName(ParamStr(1));
    if Probe(Dir) or Probe(TPath.Combine(Dir, 'gallery')) then Exit(Found);
    raise Exception.Create('Missing gallery index in ' + Dir);
  end;
  Dir := ExtractFileDir(ParamStr(0));
  while Dir <> '' do
  begin
    if Probe(TPath.Combine(Dir, 'assets\gallery')) or
       Probe(TPath.Combine(Dir, 'examples\assets\gallery')) then Exit(Found);
    if Dir = ExtractFileDir(Dir) then Break;
    Dir := ExtractFileDir(Dir);
  end;
  raise Exception.Create('Pass the examples\assets directory as the first argument.');
end;

function ReadGalleryOption(const Folder, FileName: string): string;
var Path: string;
begin
  if (FileName = '') or (ExtractFileName(FileName) <> FileName) then
    raise Exception.Create('Invalid option filename in gallery index');
  Path := Folder + FileName;
  if SameText(ExtractFileExt(Path), '.gz') then
  begin
    Result := GalleryReadGz(Path);
    if Result = '' then raise Exception.Create('Cannot decompress ' + Path);
  end else Result := TFile.ReadAllText(Path, TEncoding.UTF8);
end;

const
  ImagePrefix = '__ROOT__/data/asset/img/';

function GalleryImageFile(const Folder, Url: string): string;
var Relative: string;
begin
  Result := '';
  if not StartsStr(ImagePrefix, Url) then Exit;
  Relative := Copy(Url, Length(ImagePrefix) + 1, MaxInt);
  if (Relative = '') or (Pos('..', Relative) > 0) or (Pos(':', Relative) > 0)
    or (Pos('\', Relative) > 0) or (Relative[1] = '/') then Exit;
  Result := Folder + StringReplace(Relative, '/', PathDelim, [rfReplaceAll]);
end;

function PrepareOption(const Entry: TGalleryEntry; const Text, Maps: string): string;
begin
  if (Pos('"map"', Text) > 0) or (Pos('"geo"', Text) > 0) then
    RegisterGalleryMapsFor(Text, Maps);
  GalleryPrepare(Entry.Id, Text);
  if Entry.Generated and GalleryFillGenerated(Entry.Id, Text, Result) then Exit;
  Result := Text;
end;

function GalleryNotes(const Entry: TGalleryEntry; const Text, Maps, Images: string;
  Shortened: Boolean; out Notice: string): string;
var
  D: TTyOptDiag;
  Names, FileName: string;
  Lines, Unavailable: TStringList;
  I, J: Integer;
begin
  Notice := '';
  Lines := TStringList.Create;
  Unavailable := TStringList.Create;
  try
    if Pos('"bmap"', Text) > 0 then
      Notice := 'This example requires the online Baidu Maps API.';
    if Pos('"map"', Text) > 0 then
    begin
      Names := BorderMapsMissing(Text, Maps);
      if Names = '' then Names := UnlicensedMapsMissing(Text, Maps);
      if Names <> '' then
      begin
        Notice := 'Missing map: ' + Names;
        Lines.Add('Add the corresponding GeoJSON or SVG file to ' + Maps);
      end;
      Names := ProjectionsMissing(Text);
      if Names <> '' then Notice := 'Missing projection: ' + Names;
    end;
    if Entry.Generated then
      Lines.Add('Data is generated on load. The editor shows the original option.');
    if Shortened then
      Lines.Add('Large option. Only the beginning is displayed. Apply uses the full text until edited.');
    if Pos('canvas', Entry.Lost) > 0 then
      Lines.Add('The custom canvas background is unavailable.');
    I := Pos(ImagePrefix, Text);
    while I > 0 do
    begin
      J := PosEx('"', Text, I);
      if J = 0 then Break;
      FileName := GalleryImageFile(Images, Copy(Text, I, J - I));
      if (FileName <> '') and not FileExists(FileName) then
        Lines.Add('Missing image: ' + ExtractFileName(FileName));
      I := PosEx(ImagePrefix, Text, J + 1);
    end;
    GalleryUntranscribed(Unavailable);
    for I := 0 to Unavailable.Count - 1 do
      if Pos('"@' + Unavailable.Names[I] + '"', Text) > 0 then
        Lines.Add(Unavailable.Names[I] + ' — ' + Unavailable.ValueFromIndex[I]);
    for D in TyOptDiagnose(Text) do
      if D.Kind <> odkAllClear then Lines.Add(D.Text);
    if Notice <> '' then Lines.Insert(0, Notice);
    if Lines.Count = 0 then Lines.Add('No option issues found.');
    Result := TrimRight(Lines.Text);
  finally
    Unavailable.Free;
    Lines.Free;
  end;
end;

end.
