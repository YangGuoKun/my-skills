#!/bin/bash
# ==============================================================================
# 🤖 虚拟团队自动化审计网关 (Universal Audit Gateway for @CRT)
# 作用：自动侦测当前目录技术栈，执行对应的静态检查、Linter 和单元测试。
# 输出：标准化的诊断报告，供 Claude Code 解析并生成 review_checklist.json
# ==============================================================================

echo "=================================================="
echo "🚀 [SYSTEM] 自动化审计引擎启动..."
echo "=================================================="

# 初始化状态标志
EXIT_CODE=0
AUDIT_LOG="audit_results.log"
> "$AUDIT_LOG" # 清空上次日志

log_and_print() {
    echo "$1" | tee -a "$AUDIT_LOG"
}

run_step() {
    local step_name=$1
    local command=$2
    log_and_print "⏳ 正在执行: $step_name ($command)..."
    
    # 捕获输出和错误
    if eval "$command" >> "$AUDIT_LOG" 2>&1; then
        log_and_print "✅ [通过] $step_name"
    else
        log_and_print "❌ [失败] $step_name (详情请见上方日志)"
        EXIT_CODE=1
    fi
    echo "--------------------------------------------------" >> "$AUDIT_LOG"
}

# ---------------------------------------------------------
# 🔍 阶段 1: 技术栈动态侦测与检查分发
# ---------------------------------------------------------

if [ -f "Cargo.toml" ]; then
    log_and_print "🦀 侦测到 Rust 语言工程。装载 Rust 审计规则..."
    run_step "代码格式化检查" "cargo fmt -- --check"
    run_step "Clippy 严苛静态分析" "cargo clippy --all-targets --all-features -- -D warnings"
    run_step "核心单元测试" "cargo test"

elif [ -f "go.mod" ]; then
    log_and_print "🐹 侦测到 Go 语言工程。装载 Go 审计规则..."
    run_step "代码格式化检查" "test -z \$(gofmt -l .)"
    run_step "Vet 静态与并发隐患分析" "go vet ./..."
    run_step "竞态条件与单元测试" "go test -race -v ./..."

elif [ -f "package.json" ]; then
    log_and_print "🌐 侦测到 Node.js/TS 工程。装载 TS/JS 审计规则..."
    # 假设项目中配置了 npm run lint 和 npm test
    run_step "ESLint 静态分析" "npm run lint"
    run_step "单元测试" "npm test"

elif [ -f "requirements.txt" ] || [ -f "pyproject.toml" ]; then
    log_and_print "🐍 侦测到 Python 工程。装载 Python 审计规则..."
    run_step "Flake8 / Ruff 静态分析" "ruff check . || flake8 ."
    run_step "Pytest 单元测试" "pytest"

else
    log_and_print "⚠️ 未识别到受支持的主流包管理器，跳过本地编译检查。"
fi

# ---------------------------------------------------------
# 🔍 阶段 2: 语言无关的通用安全扫描 (如硬编码密钥检查)
# ---------------------------------------------------------
log_and_print "🔒 执行通用安全红线扫描..."
if grep -r -i -E "password|secret|api_key|private_key" . \
    --exclude-dir={.git,node_modules,target,vendor,venv} \
    --exclude={audit_results.log,*.md}; then
    log_and_print "❌ [警告] 发现疑似硬编码的敏感词汇，请 @CRT 人工复核！"
    EXIT_CODE=1
else
    log_and_print "✅ [通过] 未发现明显的硬编码密钥泄露。"
fi

# ---------------------------------------------------------
# 🏁 汇总
# ---------------------------------------------------------
echo "=================================================="
if [ $EXIT_CODE -eq 0 ]; then
    log_and_print "🎉 审计完成: 所有自动化检查均已通过！代码处于健康状态。"
else
    log_and_print "🚨 审计完成: 存在未通过的检查项！@CRT 请严格审查拦截！"
fi
echo "=================================================="

exit $EXIT_CODE