# analysis/answer.R  --  Q3: What do students rent most?
# Run from the project folder:  source("analysis/answer.R")
# Question (PROJECT.md): the category with the most completed rentals by
# student renters, and that count. Each listing once.
# Writes outputs/answer.csv (key,value). Base R only; data/raw/ is never edited.

n_report <- function(label, df) cat(sprintf("%-62s %4d rows\n", label, nrow(df)))

# ---- Step 1: load (read-only) ----------------------------------------------
users    <- read.csv("data/raw/users.csv",    stringsAsFactors = FALSE)
listings <- read.csv("data/raw/listings.csv", stringsAsFactors = FALSE)
rentals  <- read.csv("data/raw/rentals.csv",  stringsAsFactors = FALSE)
cat("== LOAD ==\n")
n_report("users.csv", users)
n_report("listings.csv (two stacked exports)", listings)
n_report("rentals.csv", rentals)

# Convention 5: an empty type is not a group -> NA
users$type[users$type == ""] <- NA
cat("\nusers$type (incl. NA):\n"); print(table(users$type, useNA = "ifany"))
cat("\nrentals$status:\n");        print(table(rentals$status))

# ---- Step 2: clean, row count after every step ------------------------------
cat("\n== CLEAN ==\n")

# 2a. One listing, one row: latest exported_at per listing_id (convention 3)
listings <- listings[order(listings$listing_id, listings$exported_at), ]
listings <- listings[!duplicated(listings$listing_id, fromLast = TRUE), ]
n_report("listings after keeping latest exported_at per listing_id", listings)
stopifnot(!anyDuplicated(listings$listing_id))

# 2b. Completed rentals only (convention 2)
rentals <- rentals[rentals$status == "completed", ]
n_report("rentals after status == 'completed'", rentals)

# 2c. Attach renter type (lookup via match(), so rows can never be added or lost)
rentals$renter_type <- users$type[match(rentals$renter_id, users$user_id)]
n_report("rentals after attaching renter type (should be unchanged)", rentals)
cat("   renters not found in users:", sum(!rentals$renter_id %in% users$user_id), "\n")
cat("   completed rentals by renter type:\n"); print(table(rentals$renter_type, useNA = "ifany"))

# 2d. Student renters only; empty type is excluded (convention 5)
rentals <- rentals[!is.na(rentals$renter_type) & rentals$renter_type == "student", ]
n_report("rentals after renter_type == 'student'", rentals)

# 2e. Attach category without losing rentals of deleted listings (convention 6)
rentals$category <- listings$category[match(rentals$listing_id, listings$listing_id)]
n_report("rentals after attaching category (should be unchanged)", rentals)
cat("   rentals with NA category (deleted listing):", sum(is.na(rentals$category)), "\n")
cat("   deleted-listing ids among them:",
    paste(sort(unique(rentals$listing_id[is.na(rentals$category)])), collapse = ", "), "\n")

# ---- Step 3: compute --------------------------------------------------------
cat("\n== COMPUTE ==\n")
ranked <- rentals[!is.na(rentals$category), ]          # NA category stays out of the ranking
n_report("student completed rentals with a known category (ranked)", ranked)
counts <- as.data.frame(table(category = ranked$category), stringsAsFactors = FALSE)
names(counts)[2] <- "completed_rentals"
counts <- counts[order(-counts$completed_rentals, counts$category), ]   # ties: alphabetical
cat("\ncompleted student rentals by category:\n"); print(counts, row.names = FALSE)
cat("   (unranked, deleted listing / NA category:", sum(is.na(rentals$category)), ")\n")

top     <- counts[1, ]
n_ties  <- sum(counts$completed_rentals == top$completed_rentals)
if (n_ties > 1) {
  cat("\n*** TIE for first place:",
      paste(counts$category[counts$completed_rentals == top$completed_rentals], collapse = ", "),
      "-- answer.csv gets the alphabetically first one. ***\n")
} else {
  cat("\nNo tie for first place.\n")
}
cat("Top category:", top$category, "| count:", top$completed_rentals, "\n")

# ---- Step 4: write outputs/answer.csv ---------------------------------------
if (!dir.exists("outputs")) dir.create("outputs")
answer <- data.frame(
  key   = c("question", "category", "count", "produced_by"),
  value = c("Q3", top$category, as.character(top$completed_rentals), "analysis/answer.R"),
  stringsAsFactors = FALSE
)
write.csv(answer, "outputs/answer.csv", row.names = FALSE, quote = FALSE)
cat("\n== WROTE outputs/answer.csv ==\n")
cat(readLines("outputs/answer.csv"), sep = "\n")
