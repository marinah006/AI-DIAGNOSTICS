import { createClient } from 'https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2/+esm';

const SUPABASE_URL = 'https://zjyrcnfmbcttxutfrarb.supabase.co'; 
const SUPABASE_ANON_KEY = 'sb_publishable_N6beWkcmmtZbm7GkrmVxbA_aTSHHAA6';    

export const supabase = createClient(SUPABASE_URL, SUPABASE_ANON_KEY);
