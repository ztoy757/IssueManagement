#!/bin/bash
set -euo pipefail  # エラー、未定義変数、パイプライン失敗時に終了
IFS=$'\n\t'       # より厳格な単語分割

# 1. すべてのフラッシュの前にDocker DNS情報を抽出
DOCKER_DNS_RULES=$(iptables-save -t nat | grep "127\.0\.0\.11" || true)

# 既存のルールをフラッシュし既存のipsetを削除
iptables -F
iptables -X
iptables -t nat -F
iptables -t nat -X
iptables -t mangle -F
iptables -t mangle -X
ipset destroy allowed-domains 2>/dev/null || true

# 2. 内部Docker DNS解決のみを選択的に復元
if [ -n "$DOCKER_DNS_RULES" ]; then
    echo "Docker DNSルールを復元中..."
    iptables -t nat -N DOCKER_OUTPUT 2>/dev/null || true
    iptables -t nat -N DOCKER_POSTROUTING 2>/dev/null || true
    echo "$DOCKER_DNS_RULES" | xargs -L 1 iptables -t nat
else
    echo "復元するDocker DNSルールがありません"
fi

# 制限をかける前にまずDNSとlocalhostを許可
# アウトバウンドDNSを許可
iptables -A OUTPUT -p udp --dport 53 -j ACCEPT
# インバウンドDNSレスポンスを許可
iptables -A INPUT -p udp --sport 53 -j ACCEPT
# アウトバウンドSSHを許可
iptables -A OUTPUT -p tcp --dport 22 -j ACCEPT
# インバウンドSSHレスポンスを許可
iptables -A INPUT -p tcp --sport 22 -m state --state ESTABLISHED -j ACCEPT
# localhostを許可
iptables -A INPUT -i lo -j ACCEPT
iptables -A OUTPUT -o lo -j ACCEPT

# CIDRサポートでipsetを作成
ipset create allowed-domains hash:net

# GitHubメタ情報を取得し集約してIPレンジを追加
echo "GitHub IPレンジを取得中..."
gh_ranges=$(curl -s https://api.github.com/meta)
if [ -z "$gh_ranges" ]; then
    echo "エラー: GitHub IPレンジの取得に失敗"
    exit 1
fi

if ! echo "$gh_ranges" | jq -e '.web and .api and .git' >/dev/null; then
    echo "エラー: GitHub APIレスポンスに必要なフィールドが不足"
    exit 1
fi

echo "GitHub IPを処理中..."
while read -r cidr; do
    if [[ ! "$cidr" =~ ^[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}/[0-9]{1,2}$ ]]; then
        echo "エラー: GitHubメタからの無効なCIDRレンジ: $cidr"
        exit 1
    fi
    echo "GitHubレンジ $cidr を追加中"
    ipset add allowed-domains "$cidr"
done < <(echo "$gh_ranges" | jq -r '(.web + .api + .git)[]' | aggregate -q)

# その他の許可されたドメインを解決して追加
for domain in \
    "registry.npmjs.org" \
    "api.anthropic.com" \
    "sentry.io" \
    "statsig.anthropic.com" \
    "statsig.com" \
    "marketplace.visualstudio.com" \
    "vscode.blob.core.windows.net" \
    "update.code.visualstudio.com"; do
    echo "$domain を解決中..."
    ips=$(dig +noall +answer A "$domain" | awk '$4 == "A" {print $5}')
    if [ -z "$ips" ]; then
        echo "エラー: $domain の解決に失敗"
        exit 1
    fi
    
    while read -r ip; do
        if [[ ! "$ip" =~ ^[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}$ ]]; then
            echo "エラー: $domain のDNSからの無効なIP: $ip"
            exit 1
        fi
        echo "$domain 用の $ip を追加中"
        ipset add allowed-domains "$ip"
    done < <(echo "$ips")
done

# デフォルトルートからホストIPを取得
HOST_IP=$(ip route | grep default | cut -d" " -f3)
if [ -z "$HOST_IP" ]; then
    echo "エラー: ホストIPの検出に失敗"
    exit 1
fi

HOST_NETWORK=$(echo "$HOST_IP" | sed "s/\.[0-9]*$/.0\/24/")
echo "ホストネットワークを検出: $HOST_NETWORK"

# 残りのiptablesルールを設定
iptables -A INPUT -s "$HOST_NETWORK" -j ACCEPT
iptables -A OUTPUT -d "$HOST_NETWORK" -j ACCEPT

# まずデフォルトポリシーをDROPに設定
iptables -P INPUT DROP
iptables -P FORWARD DROP
iptables -P OUTPUT DROP

# まず既に承認されたトラフィックの確立済み接続を許可
iptables -A INPUT -m state --state ESTABLISHED,RELATED -j ACCEPT
iptables -A OUTPUT -m state --state ESTABLISHED,RELATED -j ACCEPT

# 次に許可ドメインへの特定のアウトバウンドトラフィックのみを許可
iptables -A OUTPUT -m set --match-set allowed-domains dst -j ACCEPT

# 即座のフィードバックのためにその他のアウトバウンドトラフィックを明示的にREJECT
iptables -A OUTPUT -j REJECT --reject-with icmp-admin-prohibited

echo "ファイアウォール設定完了"
echo "ファイアウォールルールを検証中..."
if curl --connect-timeout 5 https://example.com >/dev/null 2>&1; then
    echo "エラー: ファイアウォール検証失敗 - https://example.com にアクセスできました"
    exit 1
else
    echo "ファイアウォール検証成功 - 期待どおり https://example.com にアクセスできません"
fi

# GitHub APIアクセスを検証
if ! curl --connect-timeout 5 https://api.github.com/zen >/dev/null 2>&1; then
    echo "エラー: ファイアウォール検証失敗 - https://api.github.com にアクセスできません"
    exit 1
else
    echo "ファイアウォール検証成功 - 期待どおり https://api.github.com にアクセスできました"
fi
