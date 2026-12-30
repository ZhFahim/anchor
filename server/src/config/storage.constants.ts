export const PUBLIC_PROFILES_PREFIX = '/uploads/profiles';
export const PROFILE_IMAGE_CACHE_CONTROL =
  'private, max-age=31536000, immutable';
export const PROFILE_IMAGE_CONTENT_SECURITY_POLICY =
  "default-src 'none'; sandbox";
/** Files with any other extension are sent as plain downloads. */
export const PROFILE_IMAGE_EXTENSIONS = new Set([
  '.jpg',
  '.jpeg',
  '.png',
  '.webp',
  '.gif',
]);
