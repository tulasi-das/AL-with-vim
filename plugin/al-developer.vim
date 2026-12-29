" ============================================================
" BUSINESS CENTRAL AL DEVELOPMENT
" WSL Ubuntu + Vim 8.2 + vim-lsp + ALTool CLI
" Microsoft AL Extension Host (.NET DLL)
" No MCP required
" ============================================================


" ============================================================
" FIND MICROSOFT AL EXTENSION HOST DLL AUTOMATICALLY
" ============================================================

function! s:ALFindExtensionHost() abort

    let l:patterns = [
        \ expand('~/.vscode-server/extensions/ms-dynamics-smb.al-*/bin/Microsoft.Dynamics.Nav.EditorServices.Host.dll'),
        \ expand('~/.vscode-server-insiders/extensions/ms-dynamics-smb.al-*/bin/Microsoft.Dynamics.Nav.EditorServices.Host.dll'),
        \ expand('~/.vscode/extensions/ms-dynamics-smb.al-*/bin/Microsoft.Dynamics.Nav.EditorServices.Host.dll')
        \ ]

    let l:hosts = []

    for l:pattern in l:patterns
        call extend(l:hosts, glob(l:pattern, 0, 1))
    endfor

    let l:hosts = filter(l:hosts, 'filereadable(v:val)')

    if empty(l:hosts)
        return ''
    endif

    call sort(l:hosts)
    return l:hosts[-1]

endfunction



" ============================================================
" AL LSP DIAGNOSTICS
" ============================================================

let g:lsp_diagnostics_enabled = 1
let g:lsp_diagnostics_signs_enabled = 1
let g:lsp_diagnostics_highlights_enabled = 1

" Show diagnostic messages at the bottom of Vim
let g:lsp_diagnostics_echo_cursor = 1
let g:lsp_diagnostics_echo_delay = 200

" Use bottom command area instead of floating windows
let g:lsp_diagnostics_float_cursor = 0

let g:lsp_diagnostics_virtual_text_enabled = 1

highlight LspDiagnosticsError guifg=#ff5555 gui=bold
highlight LspDiagnosticsWarning guifg=#ffaa00 gui=bold
highlight LspDiagnosticsInformation guifg=#55aaff
highlight LspDiagnosticsHint guifg=#888888

highlight LspDiagnosticsUnderlineError gui=undercurl guisp=#ff5555
highlight LspDiagnosticsUnderlineWarning gui=undercurl guisp=#ffaa00
highlight LspDiagnosticsUnderlineInformation gui=undercurl guisp=#55aaff
highlight LspDiagnosticsUnderlineHint gui=undercurl guisp=#888888


" ============================================================
" AL FILETYPE DETECTION
" ============================================================

" Windows drives (/mnt/c ...) ignore letter case but the AL server does not,
" so codeunits/X.al and Codeunits/X.al become two objects. Use the name on disk.
function! s:ALTrueCase(path) abort

    let l:real = ''

    for l:part in split(a:path, '/')
        let l:names = readdir(l:real . '/')
        if index(l:names, l:part) < 0
            let l:part = get(filter(l:names, 'v:val ==? l:part'), 0, l:part)
        endif
        let l:real .= '/' . l:part
    endfor

    return l:real

endfunction


function! s:ALFixPathCase() abort

    let l:path = expand('<afile>:p')

    if l:path !~# '^/mnt/\a/'
        return
    endif

    let l:real = s:ALTrueCase(l:path)

    if l:real !=# l:path && filereadable(l:real)
        execute 'keepalt file ' . fnameescape(l:real)
        silent edit!
    endif

endfunction


augroup ALPathCase
    autocmd!
    autocmd BufReadPost,BufNewFile *.al nested call s:ALFixPathCase()
augroup END


augroup ALFileType
    autocmd!
    autocmd BufRead,BufNewFile *.al setlocal filetype=al
    autocmd BufEnter *.al setlocal filetype=al
augroup END


" ============================================================
" AL LSP BACKEND SELECTION
" ============================================================

if !exists('g:al_lsp_backend')
    let g:al_lsp_backend = 'microsoft'
endif

" Available:
" let g:al_lsp_backend = 'microsoft'
" let g:al_lsp_backend = 'altool'


" ============================================================
" ALTOOL CLI CONFIGURATION
" ============================================================

" The al tool does not search PATH for .NET, so point it at the dotnet in use.
" Only affects Vim and the commands it starts.
if empty($DOTNET_ROOT) && executable('dotnet')
    let $DOTNET_ROOT = fnamemodify(resolve(exepath('dotnet')), ':h')
endif

if !exists('g:al_command')
    let g:al_command = expand('~/.dotnet/tools/al')
endif


" ============================================================
" AL PROJECT ROOT
" ============================================================

function! s:ALProjectRoot() abort

    let l:manifest = findfile('app.json', expand('%:p:h') . ';')

    if empty(l:manifest)
        return ''
    endif

    return fnamemodify(l:manifest, ':p:h')

endfunction


" ============================================================
" MICROSOFT AL SEMANTIC TOKEN CAPABILITIES
" ============================================================

function! s:ALMicrosoftCapabilities(server_info) abort

    let l:caps = lsp#default_get_supported_capabilities(a:server_info)

    if has_key(l:caps, 'textDocument')
        \ && has_key(l:caps.textDocument, 'semanticTokens')
        \ && has_key(l:caps.textDocument.semanticTokens, 'tokenTypes')

        let l:types = l:caps.textDocument.semanticTokens.tokenTypes

        if index(l:types, 'namespace') < 0
            call add(l:types, 'namespace')
        endif

    endif

    return l:caps

endfunction

let g:lsp_get_supported_capabilities = [
    \ function('s:ALMicrosoftCapabilities')
    \ ]


" ============================================================
" MICROSOFT AL LANGUAGE SERVER COMMAND
" Launches the managed DLL through .NET
" ============================================================

function! s:ALMicrosoftHostCommand(server_info) abort

    let l:root = s:ALProjectRoot()

    if empty(l:root)
        echoerr "AL project root not found. Is app.json present?"
        return []
    endif

    let l:host = s:ALFindExtensionHost()

    if empty(l:host)
        echoerr "Microsoft AL Language Server DLL not found."
        return []
    endif

    if !executable('dotnet')
        echoerr "dotnet executable not found in PATH."
        return []
    endif

    " Generate session ID
    let l:session = trim(system('cat /proc/sys/kernel/random/uuid'))

    if v:shell_error != 0 || empty(l:session)
        echoerr "Could not generate AL language server session ID."
        return []
    endif

    " Launch Microsoft AL host using .NET
    return [
        \ 'dotnet',
        \ l:host,
        \ '/sessionId:' . l:session,
        \ '/logLevel:Normal'
        \ ]

endfunction


" ============================================================
" STANDALONE ALTOOL LANGUAGE SERVER COMMAND
" ============================================================

function! s:ALToolServerCommand(server_info) abort

    let l:root = s:ALProjectRoot()

    if empty(l:root)
        echoerr "AL project root not found. Is app.json present?"
        return []
    endif

    if !executable(g:al_command)
        echoerr "ALTool executable not found: " . g:al_command
        return []
    endif

    return [
        \ g:al_command,
        \ 'launchlspserver',
        \ l:root,
        \ '--packagecachepath',
        \ l:root . '/.alpackages'
        \ ]

endfunction


" ============================================================
" MICROSOFT AL WORKSPACE ROOT
" ============================================================

function! s:ALServerRoot(server_info) abort

    let l:root = s:ALProjectRoot()

    if empty(l:root)
        return ''
    endif

    return lsp#utils#path_to_uri(l:root)

endfunction


" ============================================================
" MICROSOFT AL WORKSPACE CONFIGURATION
" ============================================================

function! s:ALWorkspaceConfig(server_info) abort

    let l:root = s:ALProjectRoot()

    if empty(l:root)
        return {}
    endif

    return s:ALSettings(l:root)

endfunction


function! s:ALSettings(root) abort

    let l:root = a:root

    return {
        \ 'workspacePath': l:root,
        \ 'alResourceConfigurationSettings': {
        \     'assemblyProbingPaths': [l:root . '/.netpackages'],
        \     'codeAnalyzers': ['${CodeCop}'],
        \     'packageCachePaths': [l:root . '/.alpackages'],
        \     'enableCodeAnalysis': v:true,
        \     'backgroundCodeAnalysis': 'File',
        \     'ruleSetPath': '',
        \     'enableCodeActions': v:true,
        \     'enableExternalRulesets': v:false
        \ },
        \ 'setActiveWorkspace': v:true,
        \ 'expectedProjectReferenceDefinitions': [],
        \ 'activeWorkspaceClosure': []
        \ }

endfunction


" ============================================================
" LOAD THE PROJECT INTO THE MICROSOFT SERVER
" initialize + didChangeConfiguration alone do not load it
" ============================================================

let s:al_loaded = {}

function! s:ALActivateWorkspace(root, data) abort

    if lsp#client#is_error(a:data.response)
        unlet! s:al_loaded[a:root]
        echomsg 'al/loadManifest failed: ' . string(a:data.response)
        return
    endif

    call lsp#send_request('al-microsoft-language-server', {
        \ 'method': 'al/setActiveWorkspace',
        \ 'params': {
        \     'currentWorkspaceFolderPath': {
        \         'uri': {
        \             '$mid': 1,
        \             'fsPath': a:root,
        \             'path': a:root,
        \             'external': lsp#utils#path_to_uri(a:root),
        \             'scheme': 'file'
        \         },
        \         'name': fnamemodify(a:root, ':t'),
        \         'index': 0
        \     },
        \     'settings': s:ALSettings(a:root)
        \ },
        \ 'on_notification': {d -> execute('echomsg "AL workspace: " . ' . string(string(d.response)), '')}
        \ })

endfunction


function! s:ALLoadProject() abort

    if g:al_lsp_backend !=# 'microsoft' || &filetype !=# 'al'
        return
    endif

    let l:root = s:ALProjectRoot()

    if empty(l:root)
        return
    endif

    let l:root = substitute(fnamemodify(l:root, ':p'), '/$', '', '')

    if has_key(s:al_loaded, l:root)
        return
    endif

    let s:al_loaded[l:root] = 1

    call lsp#send_request('al-microsoft-language-server', {
        \ 'method': 'al/loadManifest',
        \ 'params': {
        \     'projectFolder': l:root,
        \     'manifest': join(readfile(l:root . '/app.json'), "\n")
        \ },
        \ 'on_notification': function('s:ALActivateWorkspace', [l:root])
        \ })

endfunction

" The server sends al/activeProjectLoaded as a request and expects a reply.
" vim-lsp ignores unknown requests, so answer it here.
function! s:ALAnswerServer(event) abort

    if get(a:event, 'server', '') !=# 'al-microsoft-language-server'
        \ || !has_key(a:event, 'request')
        \ || !has_key(a:event.request, 'id')
        \ || get(a:event.request, 'method', '') !=# 'al/activeProjectLoaded'
        return
    endif

    " vim-lsp has no public reply function, so look up its internal one
    let l:line = matchstr(execute('scriptnames'),
        \ '\d\+\ze: [^\n]*[\/]autoload[\/]lsp\.vim\>')
    call call('<SNR>' . l:line . '_send_response', [a:event.server,
        \ {'id': a:event.request.id, 'result': v:null}])

endfunction

augroup AL_LSP_REPLIES
    autocmd!
    autocmd User lsp_setup call lsp#callbag#pipe(
        \ lsp#stream(),
        \ lsp#callbag#subscribe({'next': function('s:ALAnswerServer')}))
augroup END

augroup AL_LSP_PROJECT
    autocmd!
    autocmd User lsp_buffer_enabled call s:ALLoadProject()
    autocmd User lsp_server_exit let s:al_loaded = {}
augroup END


" ============================================================
" REGISTER SELECTED AL LANGUAGE SERVER
" ============================================================

function! s:ALRegisterServer() abort

    if g:al_lsp_backend ==# 'microsoft'

        let l:host = s:ALFindExtensionHost()

        if empty(l:host)
            echohl WarningMsg
            echomsg "Microsoft AL Language Server DLL not found."
            echohl None
            return
        endif

        if !executable('dotnet')
            echoerr "dotnet executable not found."
            return
        endif

        call lsp#register_server({
            \ 'name': 'al-microsoft-language-server',
            \ 'cmd': function('s:ALMicrosoftHostCommand'),
            \ 'root_uri': function('s:ALServerRoot'),
            \ 'workspace_config': function('s:ALWorkspaceConfig'),
            \ 'allowlist': ['al'],
            \ 'languageId': {server_info -> 'al'}
            \ })

        echomsg "Microsoft AL Language Server registered."
        echomsg "Host DLL: " . l:host

    elseif g:al_lsp_backend ==# 'altool'

        if !executable(g:al_command)
            echoerr "Standalone ALTool executable not found: " . g:al_command
            return
        endif

        call lsp#register_server({
            \ 'name': 'altool-language-server',
            \ 'cmd': function('s:ALToolServerCommand'),
            \ 'root_uri': function('s:ALServerRoot'),
            \ 'allowlist': ['al'],
            \ 'languageId': {server_info -> 'al'}
            \ })

        echomsg "Standalone ALTool Language Server registered."

    else

        echoerr "Invalid AL LSP backend: " . g:al_lsp_backend
        return

    endif

endfunction


" ============================================================
" REGISTER LSP ON VIM-LSP SETUP
" ============================================================

augroup AL_LSP
    autocmd!
    autocmd User lsp_setup call s:ALRegisterServer()
augroup END


" ============================================================
" AL LSP KEYBOARD SHORTCUTS
" ============================================================

function! s:ALBufferSettings() abort

    setlocal omnifunc=lsp#complete
    setlocal signcolumn=yes

    nmap <buffer> gd <plug>(lsp-definition)
    nmap <buffer> gr <plug>(lsp-references)
    nmap <buffer> gi <plug>(lsp-implementation)
    nmap <buffer> K <plug>(lsp-hover)

    nmap <buffer> <leader>rn <plug>(lsp-rename)

    nmap <buffer> ]g <plug>(lsp-next-diagnostic)
    nmap <buffer> [g <plug>(lsp-previous-diagnostic)

    nmap <buffer> gs <plug>(lsp-document-symbol-search)
    nmap <buffer> gS <plug>(lsp-workspace-symbol-search)
    nnoremap <buffer> <leader>e :LspDocumentDiagnostics<CR>

    inoremap <buffer> <C-Space> <C-x><C-o>

endfunction

augroup AL_LSP_MAPPINGS
    autocmd!
    autocmd User lsp_buffer_enabled call s:ALBufferSettings()
augroup END


" ============================================================
" CHECK ALTOOL
" ============================================================

function! s:ALCheckTool() abort

    if !executable(g:al_command)
        throw 'ALTool executable not found: ' . g:al_command
    endif

endfunction


" ============================================================
" READ APP.JSON
" ============================================================

function! s:ALReadAppJson() abort

    let l:root = s:ALProjectRoot()

    if empty(l:root)
        throw 'Cannot find app.json. Open an AL project file first.'
    endif

    let l:file = l:root . '/app.json'

    try
        let l:json = json_decode(join(readfile(l:file), "\n"))
    catch
        throw 'Invalid app.json: ' . v:exception
    endtry

    return l:json

endfunction


" Publisher_Name_Version.app, taken from app.json
function! s:ALPackagePath(root) abort

    let l:app = s:ALReadAppJson()
    let l:name = l:app.publisher . '_' . l:app.name . '_' . l:app.version . '.app'

    " Replace characters that Windows does not allow in file names
    return a:root . '/' . substitute(l:name, '[\\/:*?"<>|]', '', 'g')

endfunction


" ============================================================
" RUN CLI COMMAND
" ============================================================

function! s:ALRunCommand(args, description) abort

    call s:ALCheckTool()

    echomsg a:description

    let l:command = shellescape(g:al_command)

    for l:arg in a:args
        let l:command .= ' ' . shellescape(l:arg)
    endfor

    let l:output = system(l:command)
    let l:exit_code = v:shell_error

    if !empty(l:output)
        for l:line in split(l:output, "\n")
            echomsg l:line
        endfor
    endif

    if l:exit_code != 0
        echoerr a:description . ' failed. Exit code: ' . l:exit_code
        return 0
    endif

    echomsg a:description . ' completed successfully.'
    return 1

endfunction


" ============================================================
" BUILD AL PROJECT
" ============================================================

function! ALBuild() abort

    try

        let l:root = s:ALProjectRoot()

        if empty(l:root)
            throw 'Cannot find AL project root.'
        endif

        let l:args = [
            \ 'compile',
            \ '/project:' . l:root,
            \ '/packagecachepath:' . l:root . '/.alpackages',
            \ '/out:' . s:ALPackagePath(l:root)
            \ ]

        let l:success = s:ALRunCommand(
            \ l:args,
            \ 'Building AL project...'
            \ )

        if l:success
            echomsg 'Package created: ' . s:ALPackagePath(l:root)
        endif

    catch
        echoerr v:exception
    endtry

endfunction


" ============================================================
" PUBLISH SETTINGS FROM .vscode/launch.json
" ============================================================

" launch.json may hold comments and trailing commas, which json_decode rejects
function! s:ALReadLaunchJson(root) abort

    let l:file = a:root . '/.vscode/launch.json'

    if !filereadable(l:file)
        throw 'No .vscode/launch.json found in ' . a:root
    endif

    let l:string = '\("\%(\\.\|[^"\\]\)*"\)'
    let l:text = join(readfile(l:file), "\n")
    let l:text = substitute(l:text, '^\%uFEFF', '', '')
    let l:text = substitute(l:text,
        \ l:string . '\|//[^\n]*\|/\*\_.\{-}\*/', '\1', 'g')
    let l:text = substitute(l:text,
        \ l:string . '\|,\ze\_s*[}\]]', '\1', 'g')

    return json_decode(l:text)

endfunction


" Load BC_SERVER_USERNAME / BC_SERVER_PASSWORD from ~/.bc_credentials
" when Vim was started without them
function! s:ALLoadCredentials() abort

    for l:name in ['BC_SERVER_USERNAME', 'BC_SERVER_PASSWORD']

        if empty(getenv(l:name)) && filereadable(expand('~/.bc_credentials'))
            let l:value = system('bash -c ' . shellescape(
                \ '. ~/.bc_credentials >/dev/null; printf %s "$' . l:name . '"'))
            if !empty(l:value)
                call setenv(l:name, l:value)
            endif
        endif

        if empty(getenv(l:name))
            throw l:name . ' is not set. Add it to ~/.bc_credentials'
        endif

    endfor

endfunction


function! s:ALPublishOptions(root) abort

    let l:configs = filter(get(s:ALReadLaunchJson(a:root), 'configurations', []),
        \ "get(v:val, 'type', '') ==# 'al' && get(v:val, 'request', '') ==# 'launch'")

    if empty(l:configs)
        throw 'launch.json has no AL "launch" configuration.'
    endif

    let l:config = l:configs[0]

    if len(l:configs) > 1
        let l:choice = inputlist(['Publish to:'] + map(copy(l:configs),
            \ "(v:key + 1) . '. ' . get(v:val, 'name', '?')"))
        if l:choice < 1 || l:choice > len(l:configs)
            throw 'Publishing cancelled.'
        endif
        let l:config = l:configs[l:choice - 1]
    endif

    if get(l:config, 'authentication', '') ==? 'UserPassword'
        call s:ALLoadCredentials()
    endif

    let l:args = []

    let l:keys = ['environmentType', 'tenant', 'authentication']

    " Passing --server makes al treat the target as on-premises
    if get(l:config, 'environmentType', '') ==? 'OnPrem'
        let l:keys += ['server', 'serverInstance', 'port']
    else
        let l:keys += ['environmentName']
    endif

    for l:key in l:keys

        let l:value = get(l:config, l:key, '')

        if !empty(l:value)
            call extend(l:args, ['--' . tolower(l:key), '' . l:value])
        endif

    endfor

    return l:args

endfunction


" ============================================================
" PUBLISH EXISTING APP PACKAGE
" ============================================================

function! ALPublish() abort

    try

        let l:root = s:ALProjectRoot()

        if empty(l:root)
            throw 'Cannot find AL project root.'
        endif

        let l:app_path = s:ALPackagePath(l:root)

        if !filereadable(l:app_path)
            throw l:app_path . ' not found. Run :ALBuild first.'
        endif

        let l:args = ['publishapp', l:app_path] + s:ALPublishOptions(l:root)

        call s:ALRunCommand(
            \ l:args,
            \ 'Publishing AL package...'
            \ )

    catch
        echoerr v:exception
    endtry

endfunction


" ============================================================
" BUILD AND PUBLISH
" ============================================================

function! ALBuildPublish() abort

    try

        let l:root = s:ALProjectRoot()

        if empty(l:root)
            throw 'Cannot find AL project root.'
        endif

        let l:build_args = [
            \ 'compile',
            \ '/project:' . l:root,
            \ '/packagecachepath:' . l:root . '/.alpackages',
            \ '/out:' . s:ALPackagePath(l:root)
            \ ]

        let l:success = s:ALRunCommand(
            \ l:build_args,
            \ 'Building AL project...'
            \ )

        if !l:success
            throw 'Build failed. Publishing cancelled.'
        endif

        let l:publish_args = ['publishapp', s:ALPackagePath(l:root)]
            \ + s:ALPublishOptions(l:root)

        let l:success = s:ALRunCommand(
            \ l:publish_args,
            \ 'Publishing AL package...'
            \ )

        if !l:success
            throw 'Publishing failed.'
        endif

    catch
        echoerr v:exception
    endtry

endfunction


" ============================================================
" AL WORKSPACE COMMAND
" ============================================================

function! ALWorkspace() abort

    try

        let l:extra = input('Workspace arguments: ')

        if empty(l:extra)
            echomsg 'No workspace arguments provided.'
            return
        endif

        let l:args = ['workspace'] + split(l:extra)

        call s:ALRunCommand(
            \ l:args,
            \ 'Running AL workspace command...'
            \ )

    catch
        echoerr v:exception
    endtry

endfunction


" ============================================================
" COMMANDS
" ============================================================

command! ALBuild call ALBuild()
command! ALPublish call ALPublish()
command! ALBuildPublish call ALBuildPublish()
command! ALWorkspace call ALWorkspace()


" ============================================================
" AL KEYBOARD SHORTCUTS
" ============================================================

augroup ALCompile
    autocmd!

    autocmd FileType al nnoremap <buffer> <F5> :ALBuildPublish<CR>
    autocmd FileType al nnoremap <buffer> <F6> :ALBuild<CR>
    autocmd FileType al nnoremap <buffer> <F7> :ALWorkspace<CR>
    autocmd FileType al nnoremap <buffer> <F8> :ALPublish<CR>

augroup END


" ============================================================
" END OF CONFIGURATION
" ============================================================
