import type { ConfigType } from '@nestjs/config';
import type { Response } from 'express';
import helmet from 'helmet';
import { NestExpressApplication } from '@nestjs/platform-express';
import * as fs from 'fs';
import { AppConfig, StorageConfig } from './config/configuration';
import {
  PROFILE_IMAGE_CACHE_CONTROL,
  PUBLIC_PROFILES_PREFIX,
} from './config/storage.constants';
import { AppValidationPipe } from './common/pipes/app-validation.pipe';

export function setupApp(app: NestExpressApplication): void {
  const appConfig = app.get<ConfigType<typeof AppConfig>>(AppConfig.KEY);
  const storageConfig = app.get<ConfigType<typeof StorageConfig>>(
    StorageConfig.KEY,
  );

  app.useBodyParser('json', { limit: '30mb' });

  app.use(helmet());

  // AI apps that run in a browser read where to sign in from this header.
  const exposedHeaders = ['WWW-Authenticate'];
  app.enableCors(
    appConfig.corsOrigins.length > 0
      ? { origin: appConfig.corsOrigins, exposedHeaders }
      : { exposedHeaders },
  );

  for (const dir of [storageConfig.profilesDir, storageConfig.attachmentsDir]) {
    if (!fs.existsSync(dir)) {
      fs.mkdirSync(dir, { recursive: true });
    }
  }

  // Serve profile images only
  app.useStaticAssets(storageConfig.profilesDir, {
    prefix: PUBLIC_PROFILES_PREFIX,
    setHeaders: (res: Response) =>
      res.setHeader('Cache-Control', PROFILE_IMAGE_CACHE_CONTROL),
  });

  app.useGlobalPipes(new AppValidationPipe());
}
