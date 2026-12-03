-- RAIGON ART: Wholesale Stock Tracker Tables
-- Run this in Supabase SQL Editor to enable cloud sync across devices

CREATE TABLE IF NOT EXISTS public.wholesale_shops (
    id TEXT PRIMARY KEY,
    name TEXT NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.wholesale_branches (
    id TEXT PRIMARY KEY,
    shop_id TEXT NOT NULL REFERENCES public.wholesale_shops(id) ON DELETE CASCADE,
    name TEXT NOT NULL,
    site_codes JSONB DEFAULT '[]'::jsonb,
    address_keywords JSONB DEFAULT '[]'::jsonb,
    low_stock_threshold INTEGER DEFAULT 5,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.wholesale_invoices (
    id TEXT PRIMARY KEY,
    shop_id TEXT NOT NULL REFERENCES public.wholesale_shops(id) ON DELETE CASCADE,
    branch_id TEXT NOT NULL REFERENCES public.wholesale_branches(id) ON DELETE CASCADE,
    invoice_number TEXT NOT NULL,
    invoice_date TEXT,
    po_number TEXT,
    consignee_name TEXT,
    total_qty INTEGER DEFAULT 0,
    file_name TEXT,
    items JSONB DEFAULT '[]'::jsonb,
    uploaded_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.wholesale_sales_reports (
    id TEXT PRIMARY KEY,
    shop_id TEXT NOT NULL REFERENCES public.wholesale_shops(id) ON DELETE CASCADE,
    branch_id TEXT NOT NULL REFERENCES public.wholesale_branches(id) ON DELETE CASCADE,
    site_code TEXT,
    file_name TEXT NOT NULL,
    file_hash TEXT NOT NULL,
    date_range_start TEXT,
    date_range_end TEXT,
    total_sold_qty INTEGER DEFAULT 0,
    items JSONB DEFAULT '[]'::jsonb,
    uploaded_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.wholesale_adjustments (
    id TEXT PRIMARY KEY,
    shop_id TEXT NOT NULL REFERENCES public.wholesale_shops(id) ON DELETE CASCADE,
    branch_id TEXT NOT NULL REFERENCES public.wholesale_branches(id) ON DELETE CASCADE,
    article_code TEXT NOT NULL,
    description TEXT NOT NULL,
    quantity_delta INTEGER NOT NULL,
    reason TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_wholesale_branches_shop ON public.wholesale_branches (shop_id);
CREATE INDEX IF NOT EXISTS idx_wholesale_invoices_branch ON public.wholesale_invoices (branch_id);
CREATE INDEX IF NOT EXISTS idx_wholesale_invoices_num ON public.wholesale_invoices (invoice_number);
CREATE INDEX IF NOT EXISTS idx_wholesale_reports_branch ON public.wholesale_sales_reports (branch_id);
CREATE INDEX IF NOT EXISTS idx_wholesale_reports_hash ON public.wholesale_sales_reports (file_hash);

ALTER TABLE public.wholesale_shops ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.wholesale_branches ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.wholesale_invoices ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.wholesale_sales_reports ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.wholesale_adjustments ENABLE ROW LEVEL SECURITY;

DO $$
DECLARE
    tbl TEXT;
BEGIN
    FOREACH tbl IN ARRAY ARRAY[
        'wholesale_shops',
        'wholesale_branches',
        'wholesale_invoices',
        'wholesale_sales_reports',
        'wholesale_adjustments'
    ]
    LOOP
        IF NOT EXISTS (
            SELECT 1 FROM pg_policies WHERE tablename = tbl AND policyname = 'Allow authenticated users full access'
        ) THEN
            EXECUTE format(
                'CREATE POLICY "Allow authenticated users full access" ON public.%I FOR ALL TO authenticated USING (true) WITH CHECK (true)',
                tbl
            );
        END IF;

        IF NOT EXISTS (
            SELECT 1 FROM pg_policies WHERE tablename = tbl AND policyname = 'Allow anon full access'
        ) THEN
            EXECUTE format(
                'CREATE POLICY "Allow anon full access" ON public.%I FOR ALL TO anon USING (true) WITH CHECK (true)',
                tbl
            );
        END IF;
    END LOOP;
END $$;
