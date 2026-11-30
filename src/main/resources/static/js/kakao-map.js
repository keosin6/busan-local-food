/*
 * 카카오 지도 (맛집 상세 보기, 등록·수정 위치 선택).
 * - data-kakao-map="view": data-lat, data-lng 위치에 핀을 꽂은 지도를 그린다.
 * - data-kakao-map="pick": 지도를 누르면 그 위치를 위도·경도 입력칸(data-lat-input, data-lng-input)에 넣는다.
 *   data-kakao-geocode 버튼은 주소 입력칸(data-target-address)의 주소로 위치를 찾는다.
 * SDK가 없거나(키 미설정) 불러오지 못하면 아무것도 하지 않는다. 화면의 좌표 입력칸과 카카오맵 링크는 그대로 동작한다.
 */
(function () {
    'use strict';

    if (!window.kakao || !window.kakao.maps || typeof window.kakao.maps.load !== 'function') {
        return;
    }

    // 좌표가 없을 때 보여 줄 기본 위치: 부산시청 부근.
    var BUSAN_CENTER = { lat: 35.1798, lng: 129.0750 };

    function toNumber(value) {
        var n = parseFloat(value);
        return isFinite(n) ? n : null;
    }

    function setStatus(el, message) {
        if (el) {
            el.textContent = message;
        }
    }

    function initView(el) {
        var lat = toNumber(el.getAttribute('data-lat'));
        var lng = toNumber(el.getAttribute('data-lng'));
        if (lat === null || lng === null) {
            return;
        }
        var position = new kakao.maps.LatLng(lat, lng);
        var map = new kakao.maps.Map(el, { center: position, level: 3 });
        new kakao.maps.Marker({ map: map, position: position });
    }

    function initPicker(el) {
        var latInput = document.getElementById(el.getAttribute('data-lat-input'));
        var lngInput = document.getElementById(el.getAttribute('data-lng-input'));
        if (!latInput || !lngInput) {
            return;
        }
        var box = el.parentElement;
        var status = box ? box.querySelector('[data-kakao-map-status]') : null;

        var lat = toNumber(latInput.value);
        var lng = toNumber(lngInput.value);
        var hasPosition = lat !== null && lng !== null;
        var center = hasPosition ? new kakao.maps.LatLng(lat, lng) : new kakao.maps.LatLng(BUSAN_CENTER.lat, BUSAN_CENTER.lng);
        var map = new kakao.maps.Map(el, { center: center, level: hasPosition ? 3 : 8 });
        var marker = new kakao.maps.Marker({ position: center });
        if (hasPosition) {
            marker.setMap(map);
        }

        function choose(position, message) {
            marker.setPosition(position);
            marker.setMap(map);
            map.panTo(position);
            latInput.value = position.getLat().toFixed(7);
            lngInput.value = position.getLng().toFixed(7);
            setStatus(status, message);
        }

        kakao.maps.event.addListener(map, 'click', function (event) {
            choose(event.latLng, '지도에서 고른 위치를 저장합니다.');
        });

        var button = box ? box.querySelector('[data-kakao-geocode]') : null;
        if (!button || !kakao.maps.services) {
            return;
        }
        var geocoder = new kakao.maps.services.Geocoder();
        button.addEventListener('click', function () {
            var addressInput = document.getElementById(button.getAttribute('data-target-address'));
            var query = addressInput ? addressInput.value.trim() : '';
            if (!query) {
                setStatus(status, '주소를 먼저 입력하세요.');
                return;
            }
            geocoder.addressSearch(query, function (result, code) {
                if (code === kakao.maps.services.Status.OK && result.length > 0) {
                    choose(new kakao.maps.LatLng(result[0].y, result[0].x),
                        '주소로 찾은 위치입니다. 실제 위치와 다르면 지도를 눌러 고쳐 주세요.');
                } else {
                    setStatus(status, '주소로 위치를 찾지 못했습니다. 지도를 눌러 직접 골라 주세요.');
                }
            });
        });
    }

    kakao.maps.load(function () {
        var views = document.querySelectorAll('[data-kakao-map="view"]');
        for (var i = 0; i < views.length; i++) {
            initView(views[i]);
        }
        var pickers = document.querySelectorAll('[data-kakao-map="pick"]');
        for (var j = 0; j < pickers.length; j++) {
            initPicker(pickers[j]);
        }
    });
})();
