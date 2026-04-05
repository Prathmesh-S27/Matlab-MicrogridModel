%% EXPORT_MODEL_INFO  Export model block list, connections, parameters to CSV/TXT
%
%  Usage:  export_model_info('MainModel')
%
%  Compatible with MATLAB R2022b

function export_model_info(modelName)
    if ~bdIsLoaded(modelName)
        load_system(modelName);
    end
    
    %% ---- List all blocks ---------------------------------------------------
    blocks = find_system(modelName, 'Type', 'block');
    
    fprintf('\n======= Blocks in "%s" =======\n', modelName);
    for k = 1:numel(blocks)
        blockType  = get_param(blocks{k}, 'BlockType');
        libPath    = get_param(blocks{k}, 'ReferenceBlock');
        fprintf('  %-40s  Type: %-25s  Lib: %s\n', blocks{k}, blockType, libPath);
    end
    
    %% ---- List all lines (connections) --------------------------------------
    lines = find_system(modelName, 'FindAll', 'on', 'Type', 'line');
    fprintf('\n======= Connections (%d lines) =======\n', numel(lines));
    for k = 1:numel(lines)
        src = get_param(lines(k), 'SrcBlockHandle');
        dst = get_param(lines(k), 'DstBlockHandle');
        if src > 0 && dst > 0
            fprintf('  %s  -->  %s\n', ...
                get_param(src, 'Name'), get_param(dst, 'Name'));
        end
    end
    
    %% ---- Export to file ----------------------------------------------------
    outFile = fullfile(fileparts(mfilename('fullpath')), '..', 'docs', ...
                       [modelName '_block_report.txt']);
    fid = fopen(outFile, 'w');
    fprintf(fid, 'Model: %s\nDate:  %s\n\n', modelName, datestr(now));
    for k = 1:numel(blocks)
        blockType = get_param(blocks{k}, 'BlockType');
        fprintf(fid, '%s\t%s\n', blocks{k}, blockType);
    end
    fclose(fid);
    fprintf('\nReport saved to: %s\n', outFile);
end
