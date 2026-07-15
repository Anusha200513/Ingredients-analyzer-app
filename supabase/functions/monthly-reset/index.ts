import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { corsHeaders } from "../_shared/cors.ts";

Deno.serve(async (req) => {
  // This function needs to be secured with a cron secret in production
  // For now, we will proceed with the logic.

  console.log("Monthly scan reset function invoked.");

  try {
    // Create an admin client to update all user rows
    const supabaseAdmin = createClient(
      Deno.env.get("SUPABASE_URL") ?? "",
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? ""
    );

    // The SQL command to reset scan_usage to 0 for all users
    const { error } = await supabaseAdmin
      .from("subscriptions")
      .update({ scan_usage: 0 })
      .neq("plan_id", "plus_monthly"); // Do not reset for unlimited 'plus' users

    if (error) {
      throw error;
    }

    console.log("Successfully reset monthly scan counts.");

    return new Response(
      JSON.stringify({ message: "Scan counts reset successfully." }),
      { headers: { ...corsHeaders, "Content-Type": "application/json" } }
    );
  } catch (error) {
    console.error("Error resetting scan counts:", error);
    return new Response(JSON.stringify({ error: error.message }), {
      status: 500,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }
});
