-- Match the application's lowercase Crockford ULID layout. A UUIDv4 supplies
-- independent random bits in both selected hex spans, outside its version and
-- variant fields. Keep the UUID encoder for existing identity mappings.
CREATE OR REPLACE FUNCTION public.mint_entity_id(kind text) RETURNS text
LANGUAGE plpgsql VOLATILE STRICT SET search_path = pg_catalog AS $$
DECLARE
    millis bigint := floor(extract(epoch FROM clock_timestamp()) * 1000)::bigint;
    entropy text := replace(gen_random_uuid()::text, '-', '');
BEGIN
    RETURN public.crockford_entity_id(kind,
        (lpad(to_hex(millis), 12, '0') || left(entropy, 12) || right(entropy, 8))::uuid);
END
$$;

-- Existing rows and foreign keys keep their original IDs.
ALTER TABLE public.users ALTER COLUMN id SET DEFAULT public.mint_entity_id('user');
ALTER TABLE public.webhook_deliveries ALTER COLUMN id SET DEFAULT public.mint_entity_id('hook_delivery');
ALTER TABLE public.webhook_secrets ALTER COLUMN id SET DEFAULT public.mint_entity_id('webhook_secret');

-- Schema 205 readers already accept the new shapes on exposed resources.
INSERT INTO public.gateway_schema_compatibility (migration_version, oldest_gateway_schema)
VALUES (209, 205);
