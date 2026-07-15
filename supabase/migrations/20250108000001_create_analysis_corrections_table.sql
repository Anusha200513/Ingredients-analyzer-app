-- Create table for storing user corrections to analysis data
CREATE TABLE analysis_corrections (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    analysis_name TEXT NOT NULL,
    original_data JSONB NOT NULL,
    corrected_data JSONB NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create index for faster queries
CREATE INDEX idx_analysis_corrections_user_id ON analysis_corrections(user_id);
CREATE INDEX idx_analysis_corrections_created_at ON analysis_corrections(created_at DESC);

-- Enable RLS (Row Level Security)
ALTER TABLE analysis_corrections ENABLE ROW LEVEL SECURITY;

-- Create policy to allow users to insert their own corrections
CREATE POLICY "Users can insert their own corrections" ON analysis_corrections
    FOR INSERT WITH CHECK (auth.uid() = user_id);

-- Create policy to allow users to view their own corrections
CREATE POLICY "Users can view their own corrections" ON analysis_corrections
    FOR SELECT USING (auth.uid() = user_id);

-- Comment on table
COMMENT ON TABLE analysis_corrections IS 'Stores user corrections to nutrition analysis data for future model improvement'; 