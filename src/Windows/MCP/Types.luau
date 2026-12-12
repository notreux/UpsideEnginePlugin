-- A tool is one thing the MCP server can ask the plugin to do. The server sends the name of the tool
-- with what it was given: { [name]: arguments }
export type Tool = {
	-- The name the server sends, which is how its code calls the tool
	name: string,

	-- Whether it changes the scene. What it does is then one step of the undo history of Studio
	changes: boolean,

	-- What it answers is sent back as JSON. It refuses with error(message, 0)
	run: (arguments: any) -> any,
}

return {}
