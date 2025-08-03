export type GetTilesArgs = {}

export type PlaceTilesArgs = {
	tiles: {
		[string]: {
			name: string,
			x: number,
			y: number,
		},
	},
}

export type ToolArgs = { GetTiles: GetTilesArgs } | { PlaceTiles: PlaceTilesArgs }

export type ToolFunction = (ToolArgs) -> string?

return {}
