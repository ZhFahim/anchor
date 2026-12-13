import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module';
import { OAuthModule } from '../auth/oauth/oauth.module';
import { NotesModule } from '../notes/notes.module';
import { PrismaModule } from '../prisma/prisma.module';
import { TagsModule } from '../tags/tags.module';
import { McpAuthGuard } from './mcp-auth.guard';
import { McpController } from './mcp.controller';
import { McpSettingsModule } from './mcp-settings.module';
import { NoteSearchService } from './note-search.service';

/** Lets AI apps work with a person's notes over the Model Context Protocol. */
@Module({
  imports: [
    PrismaModule,
    AuthModule,
    OAuthModule,
    NotesModule,
    TagsModule,
    McpSettingsModule,
  ],
  controllers: [McpController],
  providers: [McpAuthGuard, NoteSearchService],
})
export class McpModule {}
