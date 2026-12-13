program tyadvchart_gallery_data;
{$IFDEF FPC}{$mode delphi}{$H+}{$ELSE}{$APPTYPE CONSOLE}{$ENDIF}

{ Run with examples/assets/gallery as the argument. All checks use the
  checked-in harvest and d3 fixture, without creating a form or writing data. }
uses
  Classes, SysUtils, fpjson, jsonparser, tyControls.NumberText,
  tyControls.AdvanceChart.Geo, ugenerated, umaps, ualbersusa;

procedure Check(OK: Boolean; const What: string);
begin
  if not OK then raise Exception.Create(What);
end;

function LoadJSON(const Name: string): TJSONObject;
var F: TFileStream;
begin
  F := TFileStream.Create(Name, fmOpenRead or fmShareDenyNone);
  try
    Result := GetJSON(F) as TJSONObject;
  finally
    F.Free;
  end;
end;

procedure CheckGenerated(const Gallery: string);
var
  Index, Entry, Skeleton: TJSONObject;
  Entries, Fill: TJSONArray;
  I, K, N: Integer;
  Counts: array[0..7] of Integer;
  Paths, Hashes: TStringArray;
  Id, FileName, S: string;
  Data: TJSONData;
begin
  N := 0;
  Index := LoadJSON(Gallery + 'index.json');
  try
    Entries := Index.Arrays['entries'];
    for I := 0 to Entries.Count - 1 do
    begin
      Entry := Entries.Objects[I];
      FileName := Entry.Get('file', '');
      if ExtractFileExt(FileName) = '.gz' then
      begin
        S := GalleryReadGz(Gallery + FileName);
        { The harvest recorded JavaScript string lengths in UTF-16 code units. }
        {$IFDEF FPC}
        Check(Length(UTF8Decode(S)) = Entry.Integers['bytes'], FileName);
        {$ELSE}
        Check(Length(S) = Entry.Integers['bytes'], FileName);
        {$ENDIF}
      end;
      if not (Entry.Find('generated') is TJSONObject) then Continue;
      Inc(N);
      Id := Entry.Strings['id'];
      Fill := Entry.Objects['generated'].Arrays['fill'];
      Paths := GalleryGeneratedPaths(Id);
      Check(Length(Paths) = Fill.Count, Id + ' paths');
      Check(GalleryGeneratedHash(Id, Hashes, Counts), Id + ' generator');
      for K := 0 to High(Paths) do
      begin
        Check(Paths[K] = Fill.Objects[K].Strings['path'], Id + ' path ' + Paths[K]);
        Check(Counts[K] = Fill.Objects[K].Integers['count'], Id + ' count ' + Paths[K]);
        Check(Hashes[K] = Fill.Objects[K].Strings['hash'], Id + ' hash ' + Paths[K]);
      end;
    end;
    Check(N = 6, 'Expected six generated examples');
  finally
    Index.Free;
  end;

  { Check the JSON writer separately from the hash sink. }
  Skeleton := LoadJSON(Gallery + 'heatmap-large.json');
  try
    Check(GalleryFillGenerated('heatmap-large', Skeleton.AsJSON, S), 'fill heatmap');
  finally
    Skeleton.Free;
  end;
  Data := GetJSON(S);
  try
    Check(TJSONObject(Data).Arrays['series'].Objects[0].Arrays['data'].Count = 20301, 'heatmap rows');
    Check(TJSONObject(Data).Objects['visualMap'].Integers['max'] = 1, 'heatmap metadata');
  finally
    Data.Free;
  end;
  S := GalleryReadGz(GalleryDataDir + 'lines-airline-tables.json.gz');
  Check(Pos('St-François', S) > 0, 'UTF-8 airport name');
end;

procedure CheckMaps(const Maps: string);
const
  Names: array[0..6] of string = ('USA', 'iceland', 'ch', 'target_map',
    'Beef_cuts_France', 'iceland_svg', 'sicily');
var
  I: Integer;
  Geo, Special: string;
begin
  for I := Low(Names) to High(Names) do
  begin
    RegisterGalleryMapsFor('{"geo":{"map":"' + Names[I] + '"}}', Maps);
    Check(TyChartMapRegistered(Names[I]), 'register map ' + Names[I]);
    Check(TyGeoMapIsSvg(Names[I]) = (I >= 4), 'map type ' + Names[I]);
  end;
  Check(TyChartGetMap('USA', Geo, Special) and (Pos('Alaska', Special) > 0), 'USA special areas');
  Check(TyChartGetMap('ch', Geo, Special) and (Pos('Zürich', Geo) > 0), 'UTF-8 region name');
  Check(BorderMapsMissing('{"geo":{"map":"world"}}', Maps) = '"world"', 'unshipped map');
  Check(UnlicensedMapsMissing('{"geo":{"map":"flight-seats"}}', Maps) = '"flight-seats"', 'SVG notice');
end;

function FromHex(const S: string): Double;
var Bits: UInt64;
begin
  Bits := TyStrToUInt64('$' + S);
  Move(Bits, Result, SizeOf(Result));
end;

function SameBits(A, B: Double): Boolean;
begin
  Result := CompareMem(@A, @B, SizeOf(Double));
end;

procedure CheckProjection(const Fixture: string);
var
  Root: TJSONObject;
  Rows, Row: TJSONArray;
  Handler: TTyGeoProjectHandler;
  Key: string;
  Kind, I, N: Integer;
  X, Y: Double;
  OK: Boolean;
begin
  RegisterAlbersUsa;
  Root := LoadJSON(Fixture);
  try
    N := 0;
    for Kind := 0 to 1 do
    begin
      if Kind = 0 then Key := 'project' else Key := 'unproject';
      Check(TyChartFindGeoProjection('@map-usa-projection.' + Key, Handler), 'register ' + Key);
      Rows := Root.Arrays[Key];
      for I := 0 to Rows.Count - 1 do
      begin
        Inc(N);
        Row := Rows.Arrays[I];
        OK := Handler(FromHex(Row.Strings[0]), FromHex(Row.Strings[1]), X, Y);
        if Row.Items[2].JSONType = jtNull then OK := not OK
        else OK := OK and SameBits(X, FromHex(Row.Strings[2])) and SameBits(Y, FromHex(Row.Strings[3]));
        Check(OK, Key + ' row ' + IntToStr(I));
      end;
    end;
    Check(N > 2500, 'projection fixtures');
  finally
    Root.Free;
  end;
end;

procedure Run;
var
  Gallery, Assets: string;
  {$IFDEF CPUX86}SavedCW: Word;{$ENDIF}
begin
  Check(ParamCount = 1, 'Pass the examples/assets/gallery directory');
  Gallery := IncludeTrailingPathDelimiter(ExpandFileName(ParamStr(1)));
  Assets := IncludeTrailingPathDelimiter(ExtractFileDir(ExcludeTrailingPathDelimiter(Gallery)));
  GalleryDataDir := Assets + 'data' + PathDelim;
  {$IFDEF CPUX86}SavedCW := Get8087CW;{$ENDIF}
  CheckGenerated(Gallery);
  CheckMaps(Assets + 'maps' + PathDelim);
  CheckProjection(ExpandFileName(Assets + '../../tests/fixtures/advchart-gallery-projection.json'));
  {$IFDEF CPUX86}Check(Get8087CW = SavedCW, 'restore x87 control word');{$ENDIF}
  WriteLn('GALLERY DATA OK');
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
