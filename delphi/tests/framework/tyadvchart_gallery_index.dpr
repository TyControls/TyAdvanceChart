program tyadvchart_gallery_index;
{$APPTYPE CONSOLE}

uses
  System.SysUtils, System.Classes, ugalleryindex;

procedure Check(Test: Boolean; const Msg: string);
begin
  if not Test then raise Exception.Create(Msg);
end;

procedure Run;
var
  Entries: TGalleryEntries;
  Entry: TGalleryEntry;
  IDs, Categories: TStringList;
  Converted, Sequences, Compressed, Generated, K: Integer;
  Folder: string;
begin
  Folder := IncludeTrailingPathDelimiter(ParamStr(1));
  Entries := LoadGalleryIndex(Folder + 'index.json');
  IDs := TStringList.Create;
  Categories := TStringList.Create;
  try
    IDs.Sorted := True;
    IDs.Duplicates := dupError;
    Categories.Sorted := True;
    Categories.Duplicates := dupIgnore;
    Converted := 0;
    Sequences := 0;
    Compressed := 0;
    Generated := 0;
    for Entry in Entries do
    begin
      IDs.Add(Entry.Id);
      Categories.Add(Entry.Category);
      if Entry.Id = 'area-basic' then Check(Entry.TitleCN = '基础面积图', 'Unicode title');
      if not Entry.Ok then
      begin
        Check(Entry.Reason <> '', 'Missing reason: ' + Entry.Id);
        Continue;
      end;
      Inc(Converted);
      Check(FileExists(Folder + Entry.FileName), Entry.FileName);
      if Entry.Generated then Inc(Generated);
      if ExtractFileExt(Entry.FileName) = '.gz' then Inc(Compressed);
      if Length(Entry.StepFiles) > 1 then
      begin
        Inc(Sequences);
        Check(Entry.LoopTo <= High(Entry.StepFiles), 'Bad loop: ' + Entry.Id);
        if Entry.Id = 'bar-race' then Check(Entry.LoopTo = -1, 'null should stop playback');
        if Entry.Id = 'pie-parliament-transition' then Check(Entry.LoopTo = 0, 'loop to first');
        for K := 0 to High(Entry.StepFiles) do
          Check(FileExists(Folder + Entry.StepFiles[K]), Entry.StepFiles[K]);
      end;
    end;
    Check((IDs.Count = 273) and (Converted = 270) and (Categories.Count = 25), 'Catalogue counts');
    Check((Sequences = 18) and (Compressed = 3) and (Generated = 6), 'Special cases');
    WriteLn(IDs.Count, ' entries, ', Categories.Count, ' categories, GALLERY INDEX OK');
  finally
    Categories.Free;
    IDs.Free;
  end;
end;

begin
  try
    Run;
  except
    on E: Exception do
    begin
      WriteLn(E.ClassName, ': ', E.Message);
      ExitCode := 1;
    end;
  end;
end.
