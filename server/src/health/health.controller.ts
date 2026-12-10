import { Controller, Get } from '@nestjs/common';
import { SUPPORTED_PROTOCOLS } from '../common/protocol/protocol.constants';
import { readAppVersion } from '../common/utils/app-version.util';
import { SkipProtocolGate } from '../common/protocol/skip-protocol-gate.decorator';

@Controller('api/health')
@SkipProtocolGate()
export class HealthController {
  @Get()
  check() {
    return {
      status: 'ok',
      app: 'anchor',
      version: readAppVersion(),
      protocols: SUPPORTED_PROTOCOLS,
      timestamp: new Date().toISOString(),
    };
  }
}
