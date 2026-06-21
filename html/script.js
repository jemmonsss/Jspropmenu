let categoriesData = {};

document.addEventListener('DOMContentLoaded', function() {
    // Listen for messages from the client
    window.addEventListener('message', function(event) {
        const data = event.data;
        if (data.action === 'open') {
            document.getElementById('menu').classList.remove('hidden');
            document.getElementById('mainSection').classList.remove('hidden');
            document.getElementById('clearAreaSection').classList.add('hidden');
            populateMenu(data.categories);
        } else if (data.action === 'close') {
            document.getElementById('menu').classList.add('hidden');
        }
    });

    // Populate category select and store categories
    function populateMenu(categories) {
        categoriesData = categories;
        const categorySelect = document.getElementById('categorySelect');
        categorySelect.innerHTML = '';
        for (const category in categories) {
            const option = document.createElement('option');
            option.value = category;
            option.textContent = category;
            categorySelect.appendChild(option);
        }
        updatePropList();
    }

    // Update list of props based on selected category
    function updatePropList() {
        const selectedCategory = document.getElementById('categorySelect').value;
        const propSelect = document.getElementById('propSelect');
        propSelect.innerHTML = '';
        const props = categoriesData[selectedCategory];
        if (props) {
            props.forEach(prop => {
                const option = document.createElement('option');
                option.value = prop;
                option.textContent = prop;
                propSelect.appendChild(option);
            });
        }
    }

    document.getElementById('categorySelect').addEventListener('change', updatePropList);

    // Preview button
    document.getElementById('previewBtn').addEventListener('click', function() {
        const selectedProp = document.getElementById('propSelect').value;
        if (!selectedProp) {
            document.getElementById('response').innerText = 'No prop selected.';
            return;
        }
        fetch(`https://${GetParentResourceName()}/spawnPreview`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json; charset=UTF-8' },
            body: JSON.stringify({ model: selectedProp })
        })
        .then(resp => resp.json())
        .then(resp => {
            document.getElementById('response').innerText = resp.message;
        })
        .catch(err => console.error(err));
    });

    // Rotation slider
    document.getElementById('rotationSlider').addEventListener('input', function() {
        const rotation = document.getElementById('rotationSlider').value;
        fetch(`https://${GetParentResourceName()}/updateRotation`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json; charset=UTF-8' },
            body: JSON.stringify({ rotation: rotation })
        })
        .then(resp => resp.json())
        .then(resp => {
            document.getElementById('response').innerText = resp.message;
        })
        .catch(err => console.error(err));
    });

    // Height slider
    document.getElementById('heightSlider').addEventListener('input', function() {
        const height = document.getElementById('heightSlider').value;
        fetch(`https://${GetParentResourceName()}/updateHeight`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json; charset=UTF-8' },
            body: JSON.stringify({ height: height })
        })
        .then(resp => resp.json())
        .then(resp => {
            document.getElementById('response').innerText = resp.message;
        })
        .catch(err => console.error(err));
    });

    // Set Position button
    document.getElementById('setPositionBtn').addEventListener('click', function() {
        fetch(`https://${GetParentResourceName()}/startPositionMode`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json; charset=UTF-8' },
            body: JSON.stringify({})
        })
        .then(resp => resp.json())
        .then(resp => {
            document.getElementById('response').innerText = resp.message;
        })
        .catch(err => console.error(err));
    });

    // Confirm Prop button
    document.getElementById('confirmBtn').addEventListener('click', function() {
        fetch(`https://${GetParentResourceName()}/confirmProp`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json; charset=UTF-8' },
            body: JSON.stringify({})
        })
        .then(resp => resp.json())
        .then(resp => {
            document.getElementById('response').innerText = resp.message;
        })
        .catch(err => console.error(err));
    });

    // Close button
    document.getElementById('closeBtn').addEventListener('click', function() {
        fetch(`https://${GetParentResourceName()}/close`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json; charset=UTF-8' },
            body: JSON.stringify({})
        })
        .then(resp => resp.json())
        .then(resp => {
            document.getElementById('response').innerText = resp;
            document.getElementById('menu').classList.add('hidden');
        })
        .catch(err => console.error(err));
    });

    // Open Clear Area button
    document.getElementById('openClearAreaBtn').addEventListener('click', function() {
        document.getElementById('mainSection').classList.add('hidden');
        document.getElementById('clearAreaSection').classList.remove('hidden');
    });

    // Back button in clear area section
    document.getElementById('backBtn').addEventListener('click', function() {
        document.getElementById('clearAreaSection').classList.add('hidden');
        document.getElementById('mainSection').classList.remove('hidden');
    });

    // Clear Area button
    document.getElementById('clearAreaBtn').addEventListener('click', function() {
        const entityType = document.getElementById('clearType').value;
        const radius = document.getElementById('clearRadius').value;
        fetch(`https://${GetParentResourceName()}/clearArea`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json; charset=UTF-8' },
            body: JSON.stringify({ entityType: entityType, radius: radius })
        })
        .then(resp => resp.json())
        .then(resp => {
            document.getElementById('response').innerText = resp.message;
        })
        .catch(err => console.error(err));
    });
});
