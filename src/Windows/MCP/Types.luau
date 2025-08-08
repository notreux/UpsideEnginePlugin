export type GetTilesArgs = {}

export type PlaceTilesArgs = {
	tilemaps: {
		{
			tilemapName: string,
			tiles: {
				{
					tileName: string,
					x: number,
					y: number,
				}
			},
		}
	},
}

export type ToolArgs = { GetTiles: GetTilesArgs } | { PlaceTiles: PlaceTilesArgs }

export type ToolFunction = (ToolArgs) -> string?

return {}
