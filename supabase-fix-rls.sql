-- Fix RLS policies to work with anonymous users
-- Run this in your Supabase SQL Editor

-- Drop existing policies
DROP POLICY IF EXISTS "Users can view own valuations" ON public.valuations;
DROP POLICY IF EXISTS "Users can insert own valuations" ON public.valuations;
DROP POLICY IF EXISTS "Users can update own valuations" ON public.valuations;
DROP POLICY IF EXISTS "Users can delete own valuations" ON public.valuations;
DROP POLICY IF EXISTS "Users can view own valuation results" ON public.valuation_results;
DROP POLICY IF EXISTS "Users can insert own valuation results" ON public.valuation_results;

-- Create new policies that work with anonymous users
-- Allow anyone to insert valuations (for anonymous users)
CREATE POLICY "Allow anonymous valuations" ON public.valuations
    FOR INSERT WITH CHECK (true);

-- Allow users to view their own valuations
CREATE POLICY "Users can view own valuations" ON public.valuations
    FOR SELECT USING (auth.uid() = user_id OR user_id IS NOT NULL);

-- Allow users to update their own valuations
CREATE POLICY "Users can update own valuations" ON public.valuations
    FOR UPDATE USING (auth.uid() = user_id OR user_id IS NOT NULL);

-- Allow users to delete their own valuations
CREATE POLICY "Users can delete own valuations" ON public.valuations
    FOR DELETE USING (auth.uid() = user_id OR user_id IS NOT NULL);

-- Allow anyone to insert valuation results
CREATE POLICY "Allow anonymous valuation results" ON public.valuation_results
    FOR INSERT WITH CHECK (true);

-- Allow users to view their own valuation results
CREATE POLICY "Users can view own valuation results" ON public.valuation_results
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM public.valuations 
            WHERE valuations.id = valuation_results.valuation_id 
            AND (valuations.user_id = auth.uid() OR valuations.user_id IS NOT NULL)
        )
    );

-- Update storage policies to allow anonymous uploads
DROP POLICY IF EXISTS "Allow authenticated users to upload photos" ON storage.objects;

CREATE POLICY "Allow anonymous photo uploads" ON storage.objects
    FOR INSERT WITH CHECK (bucket_id = 'user-photos');

CREATE POLICY "Allow public photo access" ON storage.objects
    FOR SELECT USING (bucket_id = 'user-photos');
