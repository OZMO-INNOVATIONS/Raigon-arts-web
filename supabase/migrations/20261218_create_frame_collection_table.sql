-- RAIGON ART: Frame Collection Table & Storage Migration
-- Run this in Supabase SQL Editor for project nhqewkbztfmlophtzqmk
-- Does not touch or alter any existing tables or data.

CREATE TABLE IF NOT EXISTS public.frame_collection (
    id TEXT PRIMARY KEY,
    name TEXT NOT NULL,
    material_specs TEXT NOT NULL DEFAULT '',
    category TEXT NOT NULL,
    theme TEXT NOT NULL,
    highlights TEXT[] NOT NULL DEFAULT '{}',
    finishes TEXT[] NOT NULL DEFAULT '{Gold}',
    selling_price INTEGER NOT NULL CHECK (selling_price > 0),
    old_mrp INTEGER CHECK (old_mrp IS NULL OR old_mrp >= 0),
    status TEXT NOT NULL DEFAULT 'Published',
    image_url TEXT,
    svg_markup TEXT,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW()
);

-- Indexes for filtering and sorting
CREATE INDEX IF NOT EXISTS idx_frame_collection_created_at
    ON public.frame_collection (created_at DESC);
CREATE INDEX IF NOT EXISTS idx_frame_collection_category
    ON public.frame_collection (category);
CREATE INDEX IF NOT EXISTS idx_frame_collection_theme
    ON public.frame_collection (theme);
CREATE INDEX IF NOT EXISTS idx_frame_collection_status
    ON public.frame_collection (status);

-- Enable RLS and set access policies
ALTER TABLE public.frame_collection ENABLE ROW LEVEL SECURITY;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_policies
        WHERE schemaname = 'public'
          AND tablename = 'frame_collection'
          AND policyname = 'Allow authenticated users full access'
    ) THEN
        CREATE POLICY "Allow authenticated users full access"
        ON public.frame_collection FOR ALL TO authenticated
        USING (true) WITH CHECK (true);
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_policies
        WHERE schemaname = 'public'
          AND tablename = 'frame_collection'
          AND policyname = 'Allow anon full access'
    ) THEN
        CREATE POLICY "Allow anon full access"
        ON public.frame_collection FOR ALL TO anon
        USING (true) WITH CHECK (true);
    END IF;
END $$;

-- Public storage bucket for frame catalog photos
INSERT INTO storage.buckets (id, name, public)
VALUES ('frame-collection', 'frame-collection', true)
ON CONFLICT (id) DO NOTHING;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_policies
        WHERE schemaname = 'storage'
          AND tablename = 'objects'
          AND policyname = 'Public read frame-collection'
    ) THEN
        CREATE POLICY "Public read frame-collection"
        ON storage.objects FOR SELECT TO public
        USING (bucket_id = 'frame-collection');
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_policies
        WHERE schemaname = 'storage'
          AND tablename = 'objects'
          AND policyname = 'Allow upload frame-collection'
    ) THEN
        CREATE POLICY "Allow upload frame-collection"
        ON storage.objects FOR INSERT TO anon, authenticated
        WITH CHECK (bucket_id = 'frame-collection');
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_policies
        WHERE schemaname = 'storage'
          AND tablename = 'objects'
          AND policyname = 'Allow update frame-collection'
    ) THEN
        CREATE POLICY "Allow update frame-collection"
        ON storage.objects FOR UPDATE TO anon, authenticated
        USING (bucket_id = 'frame-collection')
        WITH CHECK (bucket_id = 'frame-collection');
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_policies
        WHERE schemaname = 'storage'
          AND tablename = 'objects'
          AND policyname = 'Allow delete frame-collection'
    ) THEN
        CREATE POLICY "Allow delete frame-collection"
        ON storage.objects FOR DELETE TO anon, authenticated
        USING (bucket_id = 'frame-collection');
    END IF;
END $$;
