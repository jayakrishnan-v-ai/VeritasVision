function vv_setup()
%VV_SETUP  Add the project folders to the path. Run once per session.
root = fileparts(mfilename('fullpath'));
addpath(root); addpath(fullfile(root,'src')); addpath(fullfile(root,'tools'));
end
