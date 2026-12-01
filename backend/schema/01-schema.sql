-- =====================================================================================
-- Victory Today Education - complete database schema (fresh install)
-- Equivalent to running migrations 001 to 008 in order on an empty database.
-- Generated from the migrations on MySQL 8.0; tested on MySQL 8.0.46 and MariaDB 10.11.20.
-- 18 tables. No customer, order or test data. Initial settings are in 02-initial-data.sql.
--
-- Use on an EMPTY database only. For an existing database use the migrations/ folder.
-- Collation: none is forced; tables use the database default (create the database as
-- utf8mb4, see DATABASE-SETUP.txt). Two generated key columns use utf8mb4_bin on purpose.
-- =====================================================================================

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

CREATE TABLE `access_codes` (
  `id` int NOT NULL AUTO_INCREMENT,
  `order_id` int NOT NULL,
  `user_id` int NOT NULL COMMENT 'buyer',
  `book_id` int NOT NULL,
  `code_hash` char(64) NOT NULL,
  `code_last4` char(4) NOT NULL,
  `code_enc` varbinary(255) DEFAULT NULL COMMENT 'AES-256-GCM plaintext, nulled once redeemed',
  `status` enum('active','redeemed','revoked') NOT NULL DEFAULT 'active',
  `redeemed_by_user_id` int DEFAULT NULL,
  `redeemed_at` datetime DEFAULT NULL,
  `revoked_at` datetime DEFAULT NULL,
  `revoked_reason` varchar(255) DEFAULT NULL,
  `replaced_by_id` int DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `code_hash` (`code_hash`),
  KEY `idx_access_codes_order` (`order_id`),
  KEY `user_id` (`user_id`),
  KEY `book_id` (`book_id`),
  CONSTRAINT `access_codes_ibfk_1` FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`),
  CONSTRAINT `access_codes_ibfk_2` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`),
  CONSTRAINT `access_codes_ibfk_3` FOREIGN KEY (`book_id`) REFERENCES `books` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
CREATE TABLE `admins` (
  `id` int NOT NULL AUTO_INCREMENT,
  `username` varchar(100) NOT NULL,
  `password_hash` varchar(255) NOT NULL,
  `created_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `username` (`username`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
CREATE TABLE `audit_logs` (
  `id` int NOT NULL AUTO_INCREMENT,
  `admin_id` int DEFAULT NULL,
  `user_id` int DEFAULT NULL,
  `action` varchar(60) NOT NULL,
  `entity_type` varchar(40) NOT NULL,
  `entity_id` int DEFAULT NULL,
  `detail` json DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_audit_entity` (`entity_type`,`entity_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
CREATE TABLE `book_access` (
  `id` int NOT NULL AUTO_INCREMENT,
  `user_id` int NOT NULL,
  `book_id` int NOT NULL,
  `order_id` int DEFAULT NULL,
  `granted_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `revoked_at` datetime DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_user_book` (`user_id`,`book_id`),
  KEY `book_id` (`book_id`),
  KEY `order_id` (`order_id`),
  CONSTRAINT `book_access_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`),
  CONSTRAINT `book_access_ibfk_2` FOREIGN KEY (`book_id`) REFERENCES `books` (`id`),
  CONSTRAINT `book_access_ibfk_3` FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
CREATE TABLE `book_preview_pages` (
  `id` int NOT NULL AUTO_INCREMENT,
  `book_id` int NOT NULL,
  `page_number` int NOT NULL,
  `file_path` varchar(500) NOT NULL COMMENT 'publicly viewable preview image',
  `created_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_book_page` (`book_id`,`page_number`),
  CONSTRAINT `book_preview_pages_ibfk_1` FOREIGN KEY (`book_id`) REFERENCES `books` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
CREATE TABLE `books` (
  `id` int NOT NULL AUTO_INCREMENT,
  `title` varchar(255) NOT NULL,
  `description` text,
  `category` varchar(100) DEFAULT NULL,
  `cover_url` varchar(500) DEFAULT NULL,
  `online_price` decimal(10,2) NOT NULL DEFAULT '0.00',
  `hardcopy_price` decimal(10,2) NOT NULL DEFAULT '0.00',
  `digital_file_path` varchar(500) DEFAULT NULL COMMENT 'server-side path only, never exposed directly to clients',
  `published` tinyint(1) NOT NULL DEFAULT '0',
  `created_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  `index_file_path` varchar(500) DEFAULT NULL COMMENT 'publicly viewable index/table-of-contents document',
  `archived` tinyint(1) NOT NULL DEFAULT '0',
  `page_count` int DEFAULT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
CREATE TABLE `commissions` (
  `id` int NOT NULL AUTO_INCREMENT,
  `order_id` int NOT NULL,
  `referral_partner_id` int NOT NULL,
  `purchase_type` enum('digital','hardcopy') NOT NULL,
  `amount` decimal(10,2) NOT NULL COMMENT 'snapshotted at order-paid time, not recomputed later',
  `status` enum('pending','payable','paid','reversed') NOT NULL DEFAULT 'pending',
  `payable_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `paid_at` datetime DEFAULT NULL,
  `payout_reference` varchar(100) DEFAULT NULL,
  `clawback_due` tinyint(1) NOT NULL DEFAULT '0',
  `reversed_at` datetime DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `order_id` (`order_id`),
  KEY `referral_partner_id` (`referral_partner_id`),
  CONSTRAINT `commissions_ibfk_1` FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`),
  CONSTRAINT `commissions_ibfk_2` FOREIGN KEY (`referral_partner_id`) REFERENCES `referral_partners` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
CREATE TABLE `hardcopy_addresses` (
  `id` int NOT NULL AUTO_INCREMENT,
  `order_id` int NOT NULL,
  `full_name` varchar(150) NOT NULL,
  `phone` varchar(20) NOT NULL,
  `address_line` text NOT NULL,
  `city` varchar(100) NOT NULL,
  `district` varchar(100) NOT NULL,
  `state` varchar(100) NOT NULL,
  `pincode` varchar(10) NOT NULL,
  `created_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `order_id` (`order_id`),
  CONSTRAINT `hardcopy_addresses_ibfk_1` FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
CREATE TABLE `orders` (
  `id` int NOT NULL AUTO_INCREMENT,
  `order_number` varchar(50) NOT NULL,
  `user_id` int NOT NULL,
  `book_id` int NOT NULL,
  `purchase_type` enum('digital','hardcopy') NOT NULL,
  `amount` decimal(10,2) NOT NULL,
  `referral_partner_id` int DEFAULT NULL,
  `status` enum('pending','paid','failed','cancelled','refunded') NOT NULL DEFAULT 'pending',
  `created_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  `paid_at` datetime DEFAULT NULL,
  `subtotal_amount` decimal(10,2) NOT NULL DEFAULT '0.00',
  `shipping_amount` decimal(10,2) NOT NULL DEFAULT '0.00',
  `gst_amount` decimal(10,2) NOT NULL DEFAULT '0.00',
  `gst_percent` decimal(5,2) NOT NULL DEFAULT '0.00',
  `gst_mode` enum('inclusive','exclusive') NOT NULL DEFAULT 'inclusive',
  `fulfilment_status` enum('not_applicable','confirmed','processing','shipped','out_for_delivery','delivered','cancelled') NOT NULL DEFAULT 'not_applicable',
  `courier` varchar(100) DEFAULT NULL,
  `tracking_number` varchar(100) DEFAULT NULL,
  `tracking_code` varchar(20) DEFAULT NULL,
  `shipped_at` datetime DEFAULT NULL,
  `referral_code_snapshot` varchar(30) DEFAULT NULL,
  `admin_flag` varchar(100) DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `order_number` (`order_number`),
  UNIQUE KEY `uq_orders_tracking_code` (`tracking_code`),
  KEY `book_id` (`book_id`),
  KEY `referral_partner_id` (`referral_partner_id`),
  KEY `idx_orders_user_created` (`user_id`,`created_at`),
  KEY `idx_orders_status_created` (`status`,`created_at`),
  CONSTRAINT `orders_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`),
  CONSTRAINT `orders_ibfk_2` FOREIGN KEY (`book_id`) REFERENCES `books` (`id`),
  CONSTRAINT `orders_ibfk_3` FOREIGN KEY (`referral_partner_id`) REFERENCES `referral_partners` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
CREATE TABLE `payment_events` (
  `id` int NOT NULL AUTO_INCREMENT,
  `event_id` varchar(100) NOT NULL,
  `event_type` varchar(60) NOT NULL,
  `payload` json DEFAULT NULL,
  `processed_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `event_id` (`event_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
CREATE TABLE `payments` (
  `id` int NOT NULL AUTO_INCREMENT,
  `order_id` int NOT NULL,
  `razorpay_order_id` varchar(100) DEFAULT NULL,
  `razorpay_payment_id` varchar(100) DEFAULT NULL,
  `razorpay_signature` varchar(255) DEFAULT NULL,
  `amount` decimal(10,2) NOT NULL,
  `status` enum('created','authorized','captured','failed','refunded') NOT NULL DEFAULT 'created',
  `raw_response` json DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  `failure_reason` varchar(255) DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_payments_rzp_order` (`razorpay_order_id`),
  UNIQUE KEY `uq_payments_rzp_payment` (`razorpay_payment_id`),
  KEY `order_id` (`order_id`),
  CONSTRAINT `payments_ibfk_1` FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
CREATE TABLE `rate_limits` (
  `bucket` varchar(190) NOT NULL,
  `window_start` datetime NOT NULL,
  `hits` int NOT NULL DEFAULT '1',
  PRIMARY KEY (`bucket`,`window_start`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
CREATE TABLE `referral_applications` (
  `id` int NOT NULL AUTO_INCREMENT,
  `name` varchar(150) NOT NULL,
  `qualification` varchar(255) DEFAULT NULL,
  `place` varchar(100) DEFAULT NULL,
  `district` varchar(100) DEFAULT NULL,
  `status` enum('Student','Scholarship','Faculty','Institution') NOT NULL,
  `phone` varchar(20) NOT NULL,
  `whatsapp` varchar(20) NOT NULL,
  `upi_id` varchar(100) DEFAULT NULL,
  `gmail` varchar(190) NOT NULL,
  `application_status` enum('pending','approved','rejected') NOT NULL DEFAULT 'pending',
  `reviewed_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `open_gmail` varchar(190) CHARACTER SET utf8mb4 COLLATE utf8mb4_bin GENERATED ALWAYS AS (if((`application_status` in (_utf8mb4'pending',_utf8mb4'approved')),lower(trim(`gmail`)),NULL)) STORED,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_open_application` (`open_gmail`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
CREATE TABLE `referral_mappings` (
  `id` int NOT NULL AUTO_INCREMENT,
  `order_id` int NOT NULL,
  `referral_partner_id` int NOT NULL,
  `created_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `order_id` (`order_id`),
  KEY `referral_partner_id` (`referral_partner_id`),
  CONSTRAINT `referral_mappings_ibfk_1` FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`),
  CONSTRAINT `referral_mappings_ibfk_2` FOREIGN KEY (`referral_partner_id`) REFERENCES `referral_partners` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
CREATE TABLE `referral_partners` (
  `id` int NOT NULL AUTO_INCREMENT,
  `application_id` int DEFAULT NULL,
  `name` varchar(150) NOT NULL,
  `phone` varchar(20) NOT NULL,
  `whatsapp` varchar(20) NOT NULL,
  `upi_id` varchar(100) DEFAULT NULL,
  `gmail` varchar(190) NOT NULL,
  `referral_code` varchar(30) NOT NULL,
  `active` tinyint(1) NOT NULL DEFAULT '1',
  `created_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  `gmail_key` varchar(190) CHARACTER SET utf8mb4 COLLATE utf8mb4_bin GENERATED ALWAYS AS (lower(trim(`gmail`))) STORED,
  PRIMARY KEY (`id`),
  UNIQUE KEY `referral_code` (`referral_code`),
  UNIQUE KEY `uq_partner_gmail` (`gmail_key`),
  KEY `application_id` (`application_id`),
  CONSTRAINT `referral_partners_ibfk_1` FOREIGN KEY (`application_id`) REFERENCES `referral_applications` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
CREATE TABLE `refunds` (
  `id` int NOT NULL AUTO_INCREMENT,
  `order_id` int NOT NULL,
  `payment_id` int NOT NULL,
  `requested_by_user_id` int DEFAULT NULL COMMENT 'NULL when an admin opened the refund',
  `reviewed_by_admin_id` int DEFAULT NULL,
  `status` enum('requested','approved','processing','refunded','rejected','failed') NOT NULL DEFAULT 'requested',
  `reason` varchar(500) NOT NULL,
  `admin_note` varchar(500) DEFAULT NULL,
  `amount` decimal(10,2) NOT NULL COMMENT 'full captured payment amount; never client-supplied',
  `razorpay_refund_id` varchar(100) DEFAULT NULL,
  `is_open` tinyint GENERATED ALWAYS AS (if((`status` in (_utf8mb4'requested',_utf8mb4'approved',_utf8mb4'processing',_utf8mb4'refunded')),1,NULL)) STORED,
  `created_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_open_refund` (`order_id`,`is_open`),
  UNIQUE KEY `uq_refunds_rzp_refund` (`razorpay_refund_id`),
  KEY `idx_refunds_status_created` (`status`,`created_at`),
  KEY `payment_id` (`payment_id`),
  CONSTRAINT `refunds_ibfk_1` FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`),
  CONSTRAINT `refunds_ibfk_2` FOREIGN KEY (`payment_id`) REFERENCES `payments` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
CREATE TABLE `settings` (
  `key` varchar(100) NOT NULL,
  `value` varchar(255) NOT NULL,
  PRIMARY KEY (`key`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
CREATE TABLE `users` (
  `id` int NOT NULL AUTO_INCREMENT,
  `name` varchar(150) NOT NULL,
  `email` varchar(190) NOT NULL,
  `phone` varchar(20) DEFAULT NULL,
  `password_hash` varchar(255) NOT NULL,
  `created_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `email` (`email`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

SET FOREIGN_KEY_CHECKS = 1;
