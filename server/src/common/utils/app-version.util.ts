import * as fs from 'fs';
import * as path from 'path';

/**
 * The server's version from package.json, which is there both under npm
 * scripts and when Node runs the build directly (Docker).
 */
export function readAppVersion(): string | undefined {
  try {
    const packageJson = JSON.parse(
      fs.readFileSync(path.join(process.cwd(), 'package.json'), 'utf8'),
    ) as { version?: string };
    return packageJson.version;
  } catch {
    return process.env.npm_package_version;
  }
}
