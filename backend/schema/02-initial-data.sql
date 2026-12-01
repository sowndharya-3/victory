-- =====================================================================================
-- Victory Today Education - essential initial configuration (run after 01-schema.sql)
-- Same values the migrations insert. Change them later in Admin > Settings.
--   commission_rate_digital / _hardcopy : referral commission in rupees per order (25)
--   gst_mode / gst_percent_*           : GST placeholders (inclusive, 0 percent) until the owner confirms
--   shipping_charge_*                  : shipping placeholders (0) until the owner confirms
-- The admin user is NOT created here: use scripts/seed_admin.php (see DEPLOY-HOSTINGER.txt).
-- =====================================================================================

SET NAMES utf8mb4;
INSERT INTO `settings` (`key`, `value`) VALUES ('commission_rate_digital','25'),('commission_rate_hardcopy','25'),('gst_mode','inclusive'),('gst_percent_digital','0'),('gst_percent_hardcopy','0'),('shipping_charge_digital','0'),('shipping_charge_hardcopy','0');
