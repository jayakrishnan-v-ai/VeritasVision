function rows = vv_read_csv(file)
%VV_READ_CSV  Read a small CSV file with optional quoted fields as a cell table.
fid = fopen(file,'r'); if fid<0, error('VeritasVision:csv','File not found: %s',file); end
rows = {}; fgetl(fid);
while true
    s = fgetl(fid); if ~ischar(s), break; end
    if isempty(strtrim(s)), continue; end
    t = regexp(s,'"([^"]*)"|([^,]+)','match');
    rows(end+1,1:numel(t)) = strrep(t,'"',''); %#ok<AGROW>
end
fclose(fid);
end
