//
//  LeafErrorMessage.swift
//  Leaf
//
//  Created by João Cláudio dos Santos Souza on 09/12/26.
//

import CloudKit
import Foundation

extension Error {
    /// A Portuguese message suitable for a Leaf screen or alert.
    var leafMessage: String {
        if let householdError = self as? HouseholdRepositoryError {
            return householdError.leafDescription
        }

        if let taskError = self as? CloudKitError {
            return taskError.leafDescription
        }

        if let cloudError = self as? CKError {
            return LeafCloudKitMessage.describe(cloudError)
        }

        if self is CancellationError {
            return "A operação foi cancelada."
        }

        if let error = self as? LocalizedError,
           let description = error.errorDescription,
           !description.isEmpty {
            return description
        }

        let error = self as NSError
        return """
        Não foi possível concluir a operação. Tente novamente. \
        Se continuar, informe ao suporte a referência \(error.domain) (\(error.code)).
        """
    }
}

// MARK: - Household and resident errors

private extension HouseholdRepositoryError {
    /// The message in Portuguese that is shown to the user.
    var leafDescription: String {
        switch self {
        case .missingRequiredName:
            return "Preencha o nome antes de continuar."

        case .missingRequiredProfileFields:
            return "Escolha um avatar e uma cor para completar o perfil."

        case .zoneMismatch:
            return """
            Este item pertence a outra residência. \
            Volte à tela inicial e abra novamente a residência correta.
            """

        case .notZoneOwner:
            return "Somente o proprietário da residência pode realizar essa ação."

        case .adminResidentMismatch:
            return """
            O perfil desta conta não corresponde ao administrador cadastrado. \
            Verifique qual Conta Apple está conectada ao iCloud.
            """

        case .notHouseholdAdmin:
            return "Somente o administrador da residência pode realizar essa ação."

        case .cannotRemoveAdministrator:
            return "O administrador não pode ser removido da própria residência."

        case .invalidTimeZone(let identifier):
            return "O fuso horário salvo para a residência é inválido: \(identifier)."

        case let .invalidRecordType(expected, actual):
            return """
            O Leaf encontrou um registro incompatível nesta residência. \
            Era esperado “\(expected)”, mas foi encontrado “\(actual)”. \
            Informe esses dois nomes ao suporte.
            """

        case .corruptedRecord(let field):
            return """
            Um registro da residência está incompleto ou contém um valor inválido \
            no campo “\(field)”. Informe esse campo ao suporte.
            """

        case .recordNotFound:
            return "O item não foi encontrado no iCloud. Atualize a tela."

        case .saveConflict:
            return """
            O item foi alterado em outro aparelho. \
            Atualize a tela, confira os dados e tente salvar novamente.
            """

        case .permissionFailure:
            return LeafCloudKitMessage.describe(.permissionFailure)

        case .zoneDeleted:
            return """
            A zona da residência está indisponível ou foi excluída. \
            Volte à tela inicial e confira se a residência ainda está acessível.
            """

        case .rateLimited(let seconds):
            return LeafCloudKitMessage.waitMessage(seconds)

        case .networkUnavailable:
            return """
            Não foi possível acessar o iCloud. \
            Verifique a conexão com a internet e tente novamente.
            """

        case .notAuthenticated:
            return LeafCloudKitMessage.describe(.notAuthenticated)

        case .cloudKit(let code):
            return LeafCloudKitMessage.describe(code)
        }
    }
}

// MARK: - Task and invitation errors defined by Leaf

private extension CloudKitError {
    /// The message in Portuguese that is shown to the user.
    var leafDescription: String {
        switch self {
        case .cannotFindHousehold:
            return """
            Nenhuma residência foi encontrada para esta conta. \
            Crie uma residência ou aceite um convite.
            """

        case .alreadyParticipatesInHousehold:
            return "Você já participa de uma residência compartilhada."

        case .unexpectedRecordType:
            return """
            O iCloud devolveu um tipo de registro diferente do esperado pelo Leaf. \
            Se o problema continuar, entre em contato com o suporte.
            """

        case .alreadyOwnsHousehold:
            return "Você já é proprietário de uma residência."

        case .assigneeOutsideHousehold:
            return "Escolha um responsável que faça parte desta residência."

        case .taskOutsideHousehold:
            return "Essa tarefa pertence a outra residência. Atualize a lista de tarefas."

        case .taskCreatorRequired:
            return "Somente quem criou essa tarefa pode realizar essa ação."

        case .invalidDayInterval:
            return """
            Não foi possível calcular o período para a data escolhida. \
            Selecione o dia novamente.
            """

        case .missingChoreReference:
            return """
            Uma conclusão está sem a referência da tarefa correspondente. \
            Se o problema continuar, informe ao suporte.
            """
        }
    }
}

// MARK: - Errors returned by Apple's CloudKit framework

private enum LeafCloudKitMessage {
    /// The message of a `CKError`. A partial failure joins the messages of its items.
    static func describe(_ error: CKError) -> String {
        if error.code == .partialFailure,
           let errors = error.partialErrorsByItemID,
           !errors.isEmpty {
            let messages = Set(errors.values.map { $0.leafMessage }).sorted()
            return "Parte da operação falhou. " + messages.joined(separator: " ")
        }

        if let seconds = error.retryAfterSeconds {
            switch error.code {
            case .requestRateLimited, .serviceUnavailable, .zoneBusy:
                return waitMessage(seconds)
            default:
                break
            }
        }

        return describe(error.code)
    }

    /// The message for a busy iCloud, with the wait time if CloudKit gave one.
    static func waitMessage(_ seconds: TimeInterval?) -> String {
        guard let seconds, seconds.isFinite, seconds > 0 else {
            return "O iCloud está ocupado. Aguarde um momento e tente novamente."
        }

        let delay = seconds.rounded(.up).formatted(.number.precision(.fractionLength(0)))
        return "O iCloud está ocupado. Tente novamente em \(delay) s."
    }

    /// The message for a CloudKit error code.
    static func describe(_ code: CKError.Code) -> String {
        switch code {
        case .internalError:
            return "O iCloud encontrou um erro interno. Tente novamente em instantes."

        case .partialFailure:
            return "Alguns itens não puderam ser processados. Atualize a tela e confira o resultado."

        case .networkUnavailable:
            return "Sem conexão com a internet. Conecte o aparelho e tente novamente."

        case .networkFailure:
            return "A comunicação com o iCloud falhou. Verifique a conexão e tente novamente."

        case .badContainer, .missingEntitlement, .badDatabase:
            return """
            Esta versão do Leaf não conseguiu acessar o banco configurado no iCloud. \
            Informe ao suporte a referência CloudKit \(code.rawValue).
            """

        case .serviceUnavailable, .requestRateLimited, .zoneBusy:
            return waitMessage(nil)

        case .notAuthenticated:
            return """
            O iCloud não conseguiu autenticar sua conta. \
            Abra Ajustes, confira se sua Conta Apple está conectada ao iCloud \
            e volte ao Leaf.
            """

        case .permissionFailure:
            return """
            Sua conta não tem permissão para essa ação. \
            Confira com o administrador se você ainda tem acesso à residência.
            """

        case .unknownItem:
            return "O item não foi encontrado no iCloud. Atualize a tela."

        case .invalidArguments, .serverRejectedRequest:
            return """
            O iCloud recusou a solicitação do Leaf. \
            Se continuar, informe ao suporte a tela e a ação realizada. \
            Referência CloudKit \(code.rawValue).
            """

        case .resultsTruncated, .limitExceeded:
            return """
            A solicitação excedeu um limite do iCloud. \
            Se o problema persistir, informe ao suporte qual lista estava aberta.
            """

        case .serverRecordChanged:
            return "O item mudou em outro aparelho. Atualize a tela antes de salvar novamente."

        case .assetFileNotFound, .assetNotAvailable:
            return "Um arquivo necessário está indisponível. Reabra o item e tente novamente."

        case .assetFileModified:
            return "O arquivo mudou durante o envio. Selecione-o novamente."

        case .incompatibleVersion:
            return "Esta versão do Leaf é incompatível com os dados. Verifique se há atualização."

        case .constraintViolation, .referenceViolation:
            return """
            O iCloud encontrou dados incompatíveis ou uma referência inválida. \
            Atualize a residência. Se continuar, informe ao suporte.
            """

        case .operationCancelled:
            return "A operação foi cancelada."

        case .changeTokenExpired:
            return "A sincronização ficou desatualizada. Recarregue os dados da residência."

        case .batchRequestFailed:
            return "Uma operação do grupo falhou. Atualize a tela e confira quais itens foram salvos."

        case .quotaExceeded:
            return """
            O espaço disponível no iCloud é insuficiente para salvar. \
            Verifique o armazenamento da conta proprietária dos dados.
            """

        case .zoneNotFound, .userDeletedZone:
            return "A zona da residência não foi encontrada. Confira se a casa ainda existe."

        case .tooManyParticipants:
            return "A residência atingiu o limite de participantes do compartilhamento."

        case .alreadyShared:
            return "Este item já está compartilhado. Abra o compartilhamento existente."

        case .managedAccountRestricted:
            return "As regras da sua Conta Apple gerenciada restringem esta ação."

        case .participantMayNeedVerification:
            return "O participante pode precisar verificar sua Conta Apple para acessar o convite."

        case .serverResponseLost:
            return """
            O iCloud não confirmou o resultado. \
            Atualize a tela antes de repetir a ação, pois ela pode ter sido concluída.
            """

        case .accountTemporarilyUnavailable:
            return "Sua conta iCloud está temporariamente indisponível. Tente novamente em instantes."

        case .participantAlreadyInvited:
            return "Essa pessoa já recebeu um convite para a residência."

        @unknown default:
            return """
            O iCloud encontrou um problema. Tente novamente. \
            Se continuar, informe ao suporte a referência CloudKit \(code.rawValue).
            """
        }
    }
}
