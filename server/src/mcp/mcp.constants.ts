export const MCP_PATH = '/api/mcp';

// Base64 makes a file a third larger, and the request body is capped at 30 MB.
export const MCP_UPLOAD_MAX_BYTES = 20 * 1024 * 1024;

// A picture larger than this is described, not sent, to the AI app.
export const MCP_IMAGE_VIEW_MAX_BYTES = 5 * 1024 * 1024;

export const MCP_SEARCH_DEFAULT_LIMIT = 20;
export const MCP_SEARCH_MAX_LIMIT = 50;
export const MCP_SEARCH_QUERY_MAX_LENGTH = 200;
