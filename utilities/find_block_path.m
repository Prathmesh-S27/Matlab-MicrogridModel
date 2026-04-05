%% FIND_BLOCK_PATH  Utility to discover exact library path of any Simulink block
%  
%  Usage:
%    find_block_path('Sine Wave')
%    find_block_path('PID')
%    find_block_path('Transfer Fcn')
%
%  Compatible with MATLAB R2022b

function find_block_path(blockNamePattern)
    % Open the Simulink library browser (loads all libraries)
    load_system('simulink');
    
    % Search
    results = find_system('simulink', ...
        'SearchDepth',   3, ...
        'LookUnderMasks','all', ...
        'FollowLinks',  'on', ...
        'Name',          blockNamePattern);
    
    if isempty(results)
        % Try regexp match
        allBlocks = find_system('simulink', 'SearchDepth', 4, 'Type', 'block');
        idx = ~cellfun('isempty', regexpi(allBlocks, blockNamePattern));
        results = allBlocks(idx);
    end
    
    fprintf('\n=== Search results for "%s" ===\n', blockNamePattern);
    if isempty(results)
        fprintf('  (no matches found)\n');
    else
        for k = 1:numel(results)
            fprintf('  %s\n', results{k});
        end
    end
    fprintf('\n');
end
