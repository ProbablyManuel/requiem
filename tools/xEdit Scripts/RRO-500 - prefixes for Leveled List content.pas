unit AddPrefixToAllEntriesInLeveledList;

var
  sPrefix: String;


function Initialize: Integer;
begin
  InputQuery('Enter', 'Prefix', sPrefix);
end;


function Process(e: IInterface): Integer;
var
  i: Integer;
  Entries, Entry: IInterface;
begin
  if (Signature(e) = 'LVLI') or (Signature(e) = 'LVLN') or (Signature(e) = 'LVSP') then begin
    Entries := ElementByPath(e, 'Leveled List Entries');
    for i := 0 to ElementCount(Entries) - 1 do begin
        if Signature(e) = 'LVLI' then
          Entry := ElementByPath(ElementByIndex(Entries, i), 'LVLO - Base Data\Item')
        else if Signature(e) = 'LVLN' then
          Entry := ElementByPath(ElementByIndex(Entries, i), 'LVLO - Base Data\NPC')
        else
          Entry := ElementByPath(ElementByIndex(Entries, i), 'LVLO - Base Data\Spell');
        Entry := WinningOverride(LinksTo(Entry));
        if not Equals(GetFile(Entry), GetFile(e)) then
          Entry := wbCopyElementToFile(Entry, GetFile(e), False, True);
        SetEditorID(Entry, sPrefix + EditorID(Entry));
    end;
  end;
end;


function Finalize: Integer;
begin

end;

end.