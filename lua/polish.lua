-- This will run last in the setup process.
-- This is just pure lua so anything that doesn't
-- fit in the normal config locations above can go here
-- vim.g.background = "dark"

-- Install the timeout-guarded clipboard provider before the first clipboard use.
require("clipboard_safe").setup()
