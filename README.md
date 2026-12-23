# WokyisWidget

Wokyis 5인치 디스플레이(1280×720)에 최적화하여 제작한 **macOS 네이티브(Swift/SwiftUI)** 전체화면 위젯 프로그램입니다.

## 주요 기능

### 4가지 핵심 위젯 + 세로 볼륨 레일
- **시계**: 5인치 화면 거리에서도 선명하게 읽히는 와이드 대형 타이포그래피, 한국어 날짜, 12/24시간 전환, 초 표시, 시스템 업타임
- **날씨 & 대기질**: Open-Meteo API(키 불필요) 기반 현재 기온, 체감온도, 최저/최고, 강수확률, 습도, 4시간/6시간 예보, **미세먼지(PM10) / 초미세먼지(PM2.5)** 등급, 도시 프리셋 및 직접 검색 지원
- **시스템 모니터**: macOS 커널 API 기반 실시간 CPU(User/System)·메모리 사용률 및 압력, 네트워크 다운로드/업로드 속도, 열 상태, 내장 SSD 및 외장/독 볼륨(APFS·ExFAT 모두 정확 측정) 용량 표시
- **Now Playing**: Apple Music / Spotify 현재 재생 곡·앨범 아트·실시간 진행 바·재생 컨트롤(`media-control` CLI 설치 시 YouTube/Chrome 등 전체 시스템 미디어도 자동 지원)
- **전용 세로 볼륨 컨트롤 (CoreAudio)**: 우측 끝 전용 세로 볼륨 레일, 음소거 버튼, 드래그/클릭 조절, 그리고 **Wokyis 화면 어디서나 마우스 스크롤 휠로 즉시 볼륨 조절** 지원

### 3가지 선택 가능 테마
1. **Apple StandBy**: 퓨어 블랙 배경, 둥근 위젯 카드, Activity 스타일 링 게이지, 앨범 아트 앰비언트 글로우, 야간 레드 틴트 모드
2. **레트로 Macintosh**: System 7 클래식 윈도우 크롬·메뉴바·디더 패턴 + 앰버 CRT / 그린 CRT 팔레트 & 스캔라인 효과
3. **모던 대시보드 (Modern HUD)**: 다크 텔레메트리 HUD, CPU/RAM/네트워크 실시간 스파크라인 그래프, 블록 게이지

### 멀티 디스플레이 & 편의 기능
- 연결된 모니터 중 **Wokyis 디스플레이 자동 감지** 및 메뉴바 영역까지 완전 전체화면 배치
- `NonActivatingPanel` 적용으로 위젯을 클릭하거나 스크롤해도 메인 모니터의 작업 포커스를 빼앗지 않음
- **통합 대시보드(상단 시계·날씨 / 하단 시스템·Now Playing)** / **스탠바이 포커스(2분할 + 자동 순환 + 음악 재생 시 자동 강조)** 레이아웃 전환
- 마우스를 Wokyis 화면에 올리면 상단(볼륨 레일과 겹치지 않는 위치)에 나타나는 퀵 전환 바 + macOS 상단 메뉴바 제어 메뉴

## 빌드 및 실행

```bash
chmod +x scripts/build-app.sh
./scripts/build-app.sh
open build/WokyisWidget.app
```

개발 모드 실행:
```bash
swift run
# 특정 테마/레이아웃으로 바로 실행
swift run WokyisWidget --theme retroMac --layout dashboard
```
