%% MODEL_CALLBACKS  Pre-load / post-load / init callbacks for models
%  Assign as model callbacks via:
%    set_param('MainModel', 'PreLoadFcn',  'model_callbacks(''preload'')');
%    set_param('MainModel', 'PostLoadFcn', 'model_callbacks(''postload'')');
%    set_param('MainModel', 'InitFcn',     'model_callbacks(''init'')');
%
%  Compatible with MATLAB R2022b

function model_callbacks(stage)
    switch lower(stage)
        case 'preload'
            fprintf('[Callback] PreLoad – loading parameters…\n');
            projectDir = fileparts(fileparts(mfilename('fullpath')));
            run(fullfile(projectDir, 'data', 'model_parameters.m'));
            run(fullfile(projectDir, 'data', 'simulation_config.m'));
            
        case 'postload'
            fprintf('[Callback] PostLoad – model loaded.\n');
            
        case 'init'
            fprintf('[Callback] InitFcn – verifying workspace…\n');
            requiredVars = {'Ts','Tfinal','plant_params','ctrl_params'};
            for k = 1:numel(requiredVars)
                if ~evalin('base', sprintf('exist(''%s'',''var'')', requiredVars{k}))
                    error('Missing variable: %s. Run project_startup.m first.', requiredVars{k});
                end
            end
            fprintf('[Callback] All required variables present.\n');
            
        case 'stop'
            fprintf('[Callback] StopFcn – simulation finished.\n');
            
        otherwise
            warning('Unknown callback stage: %s', stage);
    end
end
