import { LightningElement, api, wire, track } from 'lwc';
import askAssistant from '@salesforce/apex/SkilloraAiAssistantController.askAssistant';
import getSuggestedQuestions from '@salesforce/apex/SkilloraAiAssistantController.getSuggestedQuestions';
import getAiConfigurationStatus from '@salesforce/apex/SkilloraAiAssistantController.getAiConfigurationStatus';

const STORAGE_KEY = 'skillora_ai_chat_history_v1';

export default class SkilloraAiAssistant extends LightningElement {
    @api contextPage = 'Dashboard';
    @api isAdminView = false;
    @api developerId = null;
    @api isUtilityBar = false;

    @track messages = [];
    @track suggestedQuestions = [];
    inputValue = '';
    isOpen = false;
    isTyping = false;
    activeMode = 'Skillora Live-Data Assistant';
    aiStatusNote = '';
    _msgCounter = 1;

    @wire(getAiConfigurationStatus)
    wiredConfig({ data }) {
        if (data) {
            this.activeMode = data.activeMode || this.activeMode;
            this.aiStatusNote = data.note || '';
        }
    }

    @wire(getSuggestedQuestions, { isAdminView: '$isAdminView' })
    wiredSuggestions({ data }) {
        if (data) {
            this.suggestedQuestions = data.slice(0, 6);
        }
    }

    connectedCallback() {
        this.loadHistory();
        if (this.isUtilityBar) {
            this.isOpen = true;
        }
        if (this.messages.length === 0) {
            this.seedWelcomeMessage();
        }
    }

    @api
    openChat() {
        this.isOpen = true;
        this.scrollToBottomSoon();
    }

    get showFloatingLauncher() {
        return !this.isUtilityBar;
    }

    get panelClass() {
        if (this.isUtilityBar) {
            return 'sai-panel sai-panel-utility';
        }
        return this.isOpen ? 'sai-panel sai-panel-floating sai-open' : 'sai-panel sai-panel-floating sai-hidden';
    }

    get fabClass() {
        return this.isOpen ? 'sai-fab sai-fab-active' : 'sai-fab';
    }

    get fabIcon() {
        return this.isOpen ? 'utility:close' : 'utility:chat';
    }

    get sendDisabled() {
        return this.isTyping || !this.inputValue || !this.inputValue.trim();
    }

    get hasSuggestions() {
        return this.suggestedQuestions && this.suggestedQuestions.length > 0 && this.messages.length <= 2;
    }

    get modeShortLabel() {
        return this.activeMode && this.activeMode.includes('External') ? 'External LLM' : 'Live-Data AI';
    }

    seedWelcomeMessage() {
        this.messages = [
            this.makeMessage(
                'bot',
                'Hi! I\'m **Skillora AI Assistant**.\nAsk me about matching projects, FCFS allocation, skills, applications, teams, tasks, email notifications, or live Skillora analytics.',
                { topic: 'Welcome', mode: this.activeMode, confident: true, followUps: [] }
            )
        ];
    }

    loadHistory() {
        try {
            const raw = window.sessionStorage.getItem(STORAGE_KEY);
            if (!raw) return;
            const parsed = JSON.parse(raw);
            if (Array.isArray(parsed) && parsed.length > 0) {
                this.messages = parsed.slice(-24);
                this._msgCounter = this.messages.length + 1;
            }
        } catch (e) {
            // ignore storage errors
        }
    }

    saveHistory() {
        try {
            window.sessionStorage.setItem(STORAGE_KEY, JSON.stringify(this.messages.slice(-24)));
        } catch (e) {
            // ignore storage errors
        }
    }

    toggleOpen() {
        this.isOpen = !this.isOpen;
        if (this.isOpen) {
            this.scrollToBottomSoon();
        }
    }

    handleInput(event) {
        this.inputValue = event.target.value;
    }

    handleKeyDown(event) {
        if (event.key === 'Enter' && !event.shiftKey) {
            event.preventDefault();
            this.handleSend();
        }
    }

    handleSuggestionClick(event) {
        const text = event.currentTarget.dataset.question;
        if (!text) return;
        this.inputValue = text;
        this.handleSend();
    }

    handleClearChat() {
        this.seedWelcomeMessage();
        this.saveHistory();
    }

    handleSend() {
        const q = (this.inputValue || '').trim();
        if (!q || this.isTyping) return;

        this.messages = [...this.messages, this.makeMessage('user', q)];
        this.inputValue = '';
        this.isTyping = true;
        this.saveHistory();
        this.scrollToBottomSoon();

        askAssistant({
            question: q,
            contextPage: this.contextPage || 'Skillora',
            developerId: this.developerId || null
        })
            .then(resp => {
                const botMsg = this.makeMessage('bot', resp.answer, {
                    topic: resp.topic,
                    mode: resp.sourceMode,
                    confident: resp.confident,
                    timestamp: resp.timestamp,
                    followUps: (resp.followUpSuggestions || []).slice(0, 3)
                });
                this.messages = [...this.messages, botMsg];
                this.saveHistory();
            })
            .catch(err => {
                const msg = err && err.body && err.body.message ? err.body.message : 'Unable to reach Skillora AI Assistant right now. Please try again.';
                this.messages = [...this.messages, this.makeMessage('bot', msg, { topic: 'Error', confident: false })];
            })
            .finally(() => {
                this.isTyping = false;
                this.scrollToBottomSoon();
            });
    }

    makeMessage(role, text, meta = {}) {
        const id = `msg-${this._msgCounter++}-${Date.now()}`;
        const isBot = role === 'bot';
        return {
            id,
            isBot,
            rowClass: isBot ? 'sai-row sai-row-bot' : 'sai-row sai-row-user',
            bubbleClass: isBot ? 'sai-bubble sai-bubble-bot' : 'sai-bubble sai-bubble-user',
            rawText: text || '',
            lines: this.parseFormattedLines(text || ''),
            topic: meta.topic || '',
            hasTopic: Boolean(meta.topic),
            mode: meta.mode || '',
            confident: meta.confident !== false,
            lowConfidence: isBot && meta.confident === false,
            timestamp: meta.timestamp || new Date().toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' }),
            followUps: (meta.followUps || []).map((f, i) => ({ id: `${id}-fu-${i}`, text: f })),
            hasFollowUps: Boolean(meta.followUps && meta.followUps.length > 0)
        };
    }

    /**
     * XSS-safe parser turning newlines and **bold** / `code` into declarative segments (no innerHTML).
     */
    parseFormattedLines(text) {
        return text.split('\n').map((line, lIdx) => {
            const segments = [];
            const regex = /(\*\*[^*]+\*\*|`[^`]+`)/g;
            let lastIndex = 0;
            let match;
            let sIdx = 0;
            while ((match = regex.exec(line)) !== null) {
                if (match.index > lastIndex) {
                    segments.push({
                        key: `s-${lIdx}-${sIdx++}`,
                        text: line.slice(lastIndex, match.index),
                        isBold: false,
                        isCode: false,
                        isPlain: true
                    });
                }
                const token = match[0];
                if (token.startsWith('**')) {
                    segments.push({
                        key: `s-${lIdx}-${sIdx++}`,
                        text: token.slice(2, -2),
                        isBold: true,
                        isCode: false,
                        isPlain: false
                    });
                } else {
                    segments.push({
                        key: `s-${lIdx}-${sIdx++}`,
                        text: token.slice(1, -1),
                        isBold: false,
                        isCode: true,
                        isPlain: false
                    });
                }
                lastIndex = regex.lastIndex;
            }
            if (lastIndex < line.length) {
                segments.push({
                    key: `s-${lIdx}-${sIdx++}`,
                    text: line.slice(lastIndex),
                    isBold: false,
                    isCode: false,
                    isPlain: true
                });
            }
            return {
                key: `l-${lIdx}`,
                isEmpty: line.trim().length === 0,
                segments
            };
        });
    }

    scrollToBottomSoon() {
        // eslint-disable-next-line @lwc/lwc/no-async-operation
        window.setTimeout(() => {
            const el = this.template.querySelector('.sai-messages');
            if (el) {
                el.scrollTop = el.scrollHeight;
            }
        }, 60);
    }
}
