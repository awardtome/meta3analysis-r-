# Open this file in RStudio and click Source. source() provides its location.
launch_file <- tryCatch(sys.frame(1)$ofile, error = function(e) NULL)
agent_directory <- if (!is.null(launch_file)) dirname(normalizePath(launch_file, mustWork = TRUE)) else if (file.exists('app.R')) getwd() else file.path(getwd(), 'agent')
if (!file.exists(file.path(agent_directory, 'app.R'))) stop('Open agent/start.R and click Source, or set the correct app directory.')
if (!requireNamespace('shiny', quietly = TRUE)) stop('Install shiny before starting.')
shiny::runApp(agent_directory, host = '127.0.0.1', port = 8145, launch.browser = TRUE)
