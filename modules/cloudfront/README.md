# Module: cloudfront

A CloudFront distribution in front of a load balancer: HTTPS on the free
`*.cloudfront.net` address, http -> https redirect, no caching (app), AWS's
security headers, an optional WAF (edge firewall), and a random secret header
(`X-Origin-Verify`) added to every request to the load balancer.

| Output | Use |
|---|---|
| `domain_name` | The site's address. |
| `origin_verify_header_name` / `_value` | Give to the load balancer's WAF (door check), so only this distribution gets in. |

Used by: `projects/03-ecs-fargate` (Step 8).