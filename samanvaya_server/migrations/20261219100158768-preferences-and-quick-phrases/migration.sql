BEGIN;

--
-- ACTION CREATE TABLE
--
CREATE TABLE "quick_phrase" (
    "id" bigserial PRIMARY KEY,
    "authUserId" uuid NOT NULL,
    "label" text NOT NULL,
    "phraseText" text NOT NULL,
    "category" text NOT NULL DEFAULT 'general'::text,
    "locale" text NOT NULL DEFAULT 'en'::text,
    "sortOrder" bigint NOT NULL DEFAULT 0,
    "isFavorite" boolean NOT NULL DEFAULT false,
    "createdAt" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE INDEX "quick_phrase_auth_user_sort_idx" ON "quick_phrase" USING btree ("authUserId", "sortOrder");
CREATE INDEX "quick_phrase_auth_user_category_idx" ON "quick_phrase" USING btree ("authUserId", "category");

--
-- ACTION CREATE TABLE
--
CREATE TABLE "user_preferences" (
    "id" bigserial PRIMARY KEY,
    "authUserId" uuid NOT NULL,
    "preferredLanguage" text NOT NULL DEFAULT 'en'::text,
    "voiceLocale" text,
    "textScale" double precision NOT NULL DEFAULT 1.0,
    "highContrast" boolean NOT NULL DEFAULT false,
    "reduceMotion" boolean NOT NULL DEFAULT false,
    "sensoryFriendlyMode" boolean NOT NULL DEFAULT false,
    "simplifiedLayout" boolean NOT NULL DEFAULT false,
    "captionsEnabled" boolean NOT NULL DEFAULT true,
    "audioAlertsEnabled" boolean NOT NULL DEFAULT true,
    "hapticAlertsEnabled" boolean NOT NULL DEFAULT true,
    "visualAlertsEnabled" boolean NOT NULL DEFAULT true,
    "version" bigint NOT NULL DEFAULT 1,
    "createdAt" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE UNIQUE INDEX "user_preferences_auth_user_id_unique_idx" ON "user_preferences" USING btree ("authUserId");

--
-- ACTION CREATE FOREIGN KEY
--
ALTER TABLE ONLY "quick_phrase"
    ADD CONSTRAINT "quick_phrase_fk_0"
    FOREIGN KEY("authUserId")
    REFERENCES "serverpod_auth_core_user"("id")
    ON DELETE CASCADE
    ON UPDATE NO ACTION;

--
-- ACTION CREATE FOREIGN KEY
--
ALTER TABLE ONLY "user_preferences"
    ADD CONSTRAINT "user_preferences_fk_0"
    FOREIGN KEY("authUserId")
    REFERENCES "serverpod_auth_core_user"("id")
    ON DELETE CASCADE
    ON UPDATE NO ACTION;


--
-- MIGRATION VERSION FOR samanvaya
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('samanvaya', '20261219100158768-preferences-and-quick-phrases', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261219100158768-preferences-and-quick-phrases', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod', '20261016112037532', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261016112037532', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod_auth_idp
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod_auth_idp', '20261125164232178', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261125164232178', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod_auth_core
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod_auth_core', '20261016112140362', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261016112140362', "timestamp" = now();


COMMIT;
