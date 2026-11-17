locals {
  # Naming prefix for every resource: <project>-<environment>
  name_prefix = "${var.project_name}-${var.environment}"

  # Standard tags merged with any extras the caller provides
  tags = merge(
    {
      Project     = var.project_name
      Environment = var.environment
      Owner       = var.owner
      ManagedBy   = "Terraform"
      Repository  = "github.com/monika1993/infrastructure-capstone"
    },
    var.common_tags
  )
}