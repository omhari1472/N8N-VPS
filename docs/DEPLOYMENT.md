# Cloud Deployment Guide

This guide covers deploying n8n to various cloud platforms.

## ✅ Cloudflare Containers (Beta) - NOW SUPPORTED!

**Cloudflare has launched Containers (Beta) which supports Docker!** [Learn more](https://developers.cloudflare.com/containers/get-started/)

Cloudflare Containers features:
- ✅ Docker container support
- ✅ Backed by Durable Objects
- ✅ Auto-scaling
- ✅ Global edge network
- ✅ Pay-per-use pricing

**Note:** This is BETA software with some limitations. See Cloudflare Containers guide below.

## Recommended Cloud Platforms

### ✅ Supported Platforms

| Platform | Difficulty | Cost/month | Best For |
|----------|-----------|------------|----------|
| **Cloudflare Containers** | Advanced | $5+/month* | Edge deployment, global |
| **DigitalOcean Droplet** | Easy | $12+ | Startups, developers |
| **Hetzner Cloud** | Easy | €4+ | Europe, best value |
| **Linode/Akamai** | Easy | $12+ | Global, reliable |
| **AWS EC2** | Medium | $10+ | Enterprise |
| **Google Cloud Compute** | Medium | $10+ | Google ecosystem |
| **Azure VM** | Medium | $10+ | Microsoft ecosystem |
| **Oracle Cloud** | Hard | FREE* | Free tier forever |
| **Vultr** | Easy | $6+ | SSD, global |
| **Contabo** | Easy | €5+ | Europe, low cost |

\*Cloudflare Containers: $5/month Workers Paid Plan + usage-based billing

*Oracle Cloud: Free ARM instances (always free)

## Platform-Specific Guides

### 1. Cloudflare Containers (Beta)

**Recommended for: Advanced users, edge deployment, global scale**

**Important:** This is BETA software with some limitations:
- Containers sleep after idle timeout (`sleepAfter`)
- Each container backed by Durable Object (stateful per instance)
- PostgreSQL database needs external hosting or separate container
- No persistent volumes (use external storage or database)

```bash
# 1. Install prerequisites
npm install -g wrangler
npm init -y
npm install @cloudflare/containers

# 2. Create Worker project
mkdir n8n-cloudflare
cd n8n-cloudflare
npm create cloudflare@latest

# 3. Configure wrangler.jsonc
```

**Example wrangler.jsonc:**
```json
{
  "$schema": "./node_modules/wrangler/config-schema.json",
  "containers": [
    {
      "max_instances": 10,
      "class_name": "N8nContainer",
      "image": "./Dockerfile"
    }
  ],
  "durable_objects": {
    "bindings": [
      {
        "name": "N8N_CONTAINER",
        "class_name": "N8nContainer"
      }
    ]
  },
  "migrations": [
    {
      "tag": "v1",
      "new_sqlite_classes": ["N8nContainer"]
    }
  ]
}
```

**Note:** Full n8n deployment on Cloudflare Containers requires:
- External PostgreSQL (separate container or managed DB)
- Database connection string
- Careful handling of container lifecycle
- May need specialized n8n configuration for stateless operation

**Pricing:**
- **Base cost:** $5/month (Workers Paid Plan)
- **Included resources:**
  - 25 GiB-hours of memory
  - 375 vCPU-minutes
  - 200 GB-hours of disk
  - 1TB egress (North America/Europe)
- **Additional usage:**
  - Memory: $0.0000025/GiB-second
  - CPU: $0.000020/vCPU-second
  - Disk: $0.00000007/GB-second
  - Egress: $0.025/GB (after 1TB)

**Pros:**
- ✅ Global edge network
- ✅ Auto-scaling
- ✅ No server management
- ✅ Built-in DDoS protection
- ✅ Pay-per-use pricing

**Cons:**
- ⚠️ BETA (still in development)
- ⚠️ Container lifecycle management complexity
- ⚠️ No persistent volumes
- ⚠️ External database required
- ⚠️ More complex setup than VPS
- ⚠️ **NOT FREE** - Unlike Workers, requires $5/month minimum

**For most users, we recommend traditional VPS deployment instead.**

See [Cloudflare Containers Documentation](https://developers.cloudflare.com/containers/get-started/) for details.

---

### 2. DigitalOcean Droplet

**Recommended for: Most users**

```bash
# 1. Create Droplet
# - Ubuntu 22.04 LTS
# - $24/month (4GB RAM, 2 vCPU) or $12/month (2GB RAM, 1 vCPU)
# - Add your SSH key

# 2. SSH to server
ssh root@YOUR_DROPLET_IP

# 3. Install Docker
curl -fsSL https://get.docker.com -o get-docker.sh
sh get-docker.sh

# 4. Upload project (option A: SCP)
scp -r "n8n vps" root@YOUR_DROPLET_IP:~/

# OR clone from Git (option B)
git clone YOUR_REPO_URL
cd n8n-vps

# 5. Configure
cp config/.env.example config/.env
nano config/.env  # Set passwords

# 6. Deploy
./scripts/start.sh
```

**Firewall Configuration:**
- DigitalOcean Firewall: Allow TCP 22, 5678
- Or use UFW: `sudo ufw allow 5678/tcp`

**Pros:**
- Excellent docs
- Simple UI
- Great uptime
- Good support

**Cons:**
- More expensive than alternatives

---

### 2. Hetzner Cloud

**Recommended for: Europe-based users**

```bash
# 1. Create server
# - CPX11 (2GB RAM, 2 vCPU) - €4/month
# - CPX21 (4GB RAM, 3 vCPU) - €8/month
# - Ubuntu 22.04

# 2. Install Docker
curl -fsSL https://get.docker.com | sh

# 3. Upload & deploy
scp -r "n8n vps" root@YOUR_SERVER_IP:~/
ssh root@YOUR_SERVER_IP
cd "n8n vps"
cp config/.env.example config/.env
./scripts/start.sh
```

**Pros:**
- Best value in Europe
- Great performance
- Fast speeds

**Cons:**
- Limited US regions

---

### 3. Oracle Cloud (FREE)

**Recommended for: Budget-conscious users**

```bash
# 1. Create Always-Free ARM instance
# - ARM Ampere A1: 4 cores, 24GB RAM
# - Ubuntu 22.04
# - Setup via Oracle Console

# 2. Configure security
# - Add ingress rule for port 5678
# - Allow SSH on port 22

# 3. Install Docker
sudo apt update
sudo apt install docker.io docker-compose-plugin
sudo systemctl start docker
sudo usermod -aG docker $USER

# 4. Deploy
scp -r "n8n vps" ubuntu@YOUR_IP:~/
ssh ubuntu@YOUR_IP
cd "n8n vps"
./scripts/start.sh
```

**Pros:**
- FREE forever (generous free tier)
- ARM performance is good

**Cons:**
- Complex signup
- ARM-only on free tier
- Limited availability

---

### 4. AWS EC2

**Recommended for: AWS ecosystem**

```bash
# 1. Launch EC2 instance
# - Ubuntu 22.04 LTS
# - t3.small (2GB RAM) or t3.medium (4GB RAM)
# - Configure Security Group: Allow 22, 5678

# 2. Install Docker
sudo apt update
sudo apt install docker.io docker-compose-plugin
sudo usermod -aG docker ubuntu

# 3. Deploy
scp -r "n8n vps" ubuntu@YOUR_EC2_IP:~/
ssh ubuntu@YOUR_EC2_IP
cd "n8n vps"
./scripts/start.sh
```

**Security Group Rules:**
```
Type: SSH, Protocol: TCP, Port: 22, Source: Your IP
Type: Custom TCP, Port: 5678, Source: 0.0.0.0/0 (or your IP)
```

**Pros:**
- Enterprise-grade
- Scale easily
- Global regions

**Cons:**
- More complex pricing
- Steeper learning curve

---

### 5. Vultr

**Recommended for: Global users, good value**

```bash
# 1. Deploy server
# - Ubuntu 22.04
# - Regular Performance: $12/month (2GB RAM)

# 2. Install Docker
curl -fsSL https://get.docker.com | sh

# 3. Deploy
./scripts/start.sh
```

**Pros:**
- Good performance
- Global locations
- Competitive pricing

**Cons:**
- Less brand recognition

---

## Using Cloudflare with Your Deployment

You have **two options** for using Cloudflare:

### Option A: Deploy ON Cloudflare Containers (Beta)
See section above for deploying n8n directly on Cloudflare Containers.

### Option B: Deploy on VPS + Use Cloudflare Services
While you deploy your VPS, you **can** use Cloudflare for:

### ✅ Cloudflare Benefits You Can Use

**1. DNS Management**
- Point your domain to your VPS IP
- Use Cloudflare DNS

**2. Free SSL/TLS**
- Cloudflare Proxy mode for automatic HTTPS
- No certificates needed

**3. DDoS Protection**
- Enable Cloudflare proxy in DNS
- Automatic protection

**4. Firewall Rules**
- Block malicious IPs
- Rate limiting

**5. Caching (Optional)**
- Cache static assets
- Can disable for n8n (needs dynamic content)

### Setting Up Cloudflare + Your VPS

```bash
# 1. Deploy n8n on VPS (any platform above)
./scripts/start.sh

# 2. Get your VPS IP
curl ifconfig.me

# 3. In Cloudflare Dashboard:
#    - Add DNS A record: n8n.yourdomain.com → YOUR_VPS_IP
#    - Set Proxy status to "Proxied" (orange cloud) for HTTPS
#    - Or "DNS only" (grey cloud) if using nginx with certbot

# 4. Update n8n config
nano config/.env
# Set:
N8N_HOST=n8n.yourdomain.com
WEBHOOK_URL=https://n8n.yourdomain.com/

# 5. Configure firewall (if proxy disabled)
# If using Cloudflare Proxy, you can close port 5678
# If DNS only, open 5678 OR use nginx on VPS

# 6. Restart
./scripts/restart.sh
```

**With Cloudflare Proxy:**
- ✅ Free HTTPS
- ✅ DDoS protection  
- ✅ Hide your real IP
- ✅ Global CDN for static assets
- ⚠️ Webhooks: May need to whitelist Cloudflare IPs

**DNS Only Mode:**
- ✅ Use Cloudflare DNS/management
- ✅ Setup nginx + Let's Encrypt on VPS
- ⚠️ More setup required

---

## Quick Comparison

### Budget: €4-10/month
- **Hetzner** CPX11 (€4) - Europe, best value
- **Oracle Cloud** FREE ARM - Limited availability
- **Vultr** Regular ($6) - Global
- **Cloudflare Containers** $5+ - Edge network (variable costs)

### Recommended: $12-24/month
- **Hetzner** CPX21 (€8) - Europe, great value
- **DigitalOcean** $12-24 - Best balance, excellent docs
- **Linode** $12 - Great support
- **Vultr** $12 - SSD, global

### Enterprise
- **AWS EC2** - Full AWS integration
- **Google Cloud** - Google ecosystem
- **Azure** - Microsoft ecosystem
- **Cloudflare Containers** - Global edge (pay-per-use)

### Cost Notes
⚠️ **Cloudflare Workers vs Containers:**
- **Cloudflare Workers:** FREE tier with 1M requests/month
- **Cloudflare Containers:** $5/month minimum + usage billing
- Workers are stateless, Containers are stateful with Docker

💡 **Recommendation:** For n8n, VPS (Hetzner/DigitalOcean) is typically more cost-effective than Cloudflare Containers

---

## Post-Deployment Checklist

After deploying to any platform:

- [ ] ✅ Change default passwords in `.env`
- [ ] ✅ Enable authentication (`N8N_BASIC_AUTH_ACTIVE=true`)
- [ ] ✅ Set up firewall rules
- [ ] ✅ Configure domain DNS
- [ ] ✅ Enable HTTPS (Cloudflare or nginx+certbot)
- [ ] ✅ Set up automated backups (cron job)
- [ ] ✅ Configure monitoring
- [ ] ✅ Test workflows
- [ ] ✅ Secure SSH access
- [ ] ✅ Regular updates

---

## Need Help?

- Choose a platform from above
- Follow platform-specific steps
- Use Cloudflare for DNS/HTTPS/security
- Run `./scripts/start.sh` to deploy
- See [SETUP.md](SETUP.md) for detailed setup
- Check [TROUBLESHOOTING.md](TROUBLESHOOTING.md) for issues

---

**Bottom Line:** Deploy n8n on any VPS above, use Cloudflare for DNS/security! 🚀

